"""Play the game in Studio from a list of lines, through Studio's own automation server (StudioMCP.exe). It works in the
background: real clicks, keys and drags reach the game, and the mouse of the computer stays free. Studio has to be open
with the place, Rojo connected, and its MCP server on (Studio settings, "MCP").

python tools/studio/play.py script.txt outdir         (or: python tools/studio/play.py - outdir "line;;line;;line")

shot NAME              picture of the screen
look NAME x y z x y z  picture from a camera position towards a point
wait S
ui [filter]            the texts and buttons that a player sees now, with their places
tap TEXT               click the button that shows this text (exact text first, then a part of it)
click X Y              click a place on the screen (in the game's own pixels)
rclick X Y
move X Y
scroll X Y down|up N
key NAME               press a key
hold NAME S            hold a key
text WORDS             type
walk X Y Z             walk there
client FILE|=CODE      run Luau in the player's game
server FILE|=CODE      run Luau on the server
edit FILE|=CODE
console [n]            the last lines of the output
drag X1 Y1 X2 Y2
rec start|stop         a film of the game; it says where
state                  whether Studio plays
play / stop

STUDIO_ID=<first letters> picks one window in a test with several players. A phone:
    edit =game:GetService('StudioDeviceSimulatorService'):SetDeviceAsync('samsung_galaxy_a06')
and back again with StopSimulationAsync(). Pictures do not show billboards that are always on top.
"""

import base64
import glob
import json
import os
import subprocess
import sys
import threading
import queue
import time

XOFF = float(os.environ.get("XOFF", "0"))  # the notch of a simulated phone: 47.5 for samsung_galaxy_a06
HERE = os.path.dirname(os.path.abspath(__file__))
START = time.time()


def server():
    """StudioMCP.exe of the newest Studio on this computer."""
    found = glob.glob(os.path.join(os.environ["LOCALAPPDATA"], "Roblox", "Versions", "*", "StudioMCP.exe"))
    if not found:
        raise SystemExit("StudioMCP.exe was not found: update Roblox Studio")
    return max(found, key=os.path.getmtime)


class Client:
    def __init__(self):
        self.process = subprocess.Popen(
            [server()],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            creationflags=0x08000000,
        )
        self.lines = queue.Queue()
        threading.Thread(target=self.read, daemon=True).start()
        self.last = 0
        self.request(
            "initialize",
            {
                "protocolVersion": "2025-06-18",
                "capabilities": {},
                "clientInfo": {"name": "game-audit", "version": "1.0"},
            },
        )
        self.send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        self.ident = None
        self.inset = None
        for _ in range(30):
            text = self.text("list_roblox_studios", {})
            try:
                data = json.loads(text)
            except ValueError:
                data = None
            rows = data if isinstance(data, list) else (data or {}).get("studios", [])
            for row in rows:
                wanted = os.environ.get("STUDIO_ID")
                if (wanted and str(row.get("id")).startswith(wanted)) or (not wanted and "Rent" in str(row.get("name", ""))):
                    self.ident = row.get("id") or row.get("studio_id")
            if self.ident:
                break
            time.sleep(0.2)

    def read(self):
        for line in self.process.stdout:
            if line.strip():
                self.lines.put(line)

    def send(self, message):
        self.process.stdin.write((json.dumps(message) + "\n").encode("utf-8"))
        self.process.stdin.flush()

    def request(self, method, params, timeout=90):
        self.last += 1
        ident = self.last
        self.send({"jsonrpc": "2.0", "id": ident, "method": method, "params": params})
        end = time.time() + timeout
        while time.time() < end:
            try:
                line = self.lines.get(timeout=max(0.05, end - time.time()))
            except queue.Empty:
                break
            message = json.loads(line)
            if message.get("id") == ident and ("result" in message or "error" in message):
                return message
        return {"error": {"message": "no answer in %d s" % timeout}}

    def call(self, tool, args, timeout=90):
        if self.last > 1 and tool != "list_roblox_studios":
            args = dict(args, studio_id=self.ident)
        return self.request("tools/call", {"name": tool, "arguments": args}, timeout)

    def text(self, tool, args, timeout=90):
        answer = self.call(tool, args, timeout)
        if "error" in answer:
            return "ERROR " + json.dumps(answer["error"])
        return "".join(part.get("text", "") for part in answer["result"].get("content", []))

    def close(self):
        try:
            self.process.stdin.close()
            self.process.wait(timeout=3)
        except Exception:
            self.process.kill()


def code(argument):
    if argument.startswith("="):
        return argument[1:]
    with open(argument, encoding="utf-8") as handle:
        return handle.read()


UI = open(os.path.join(HERE, "ui.luau.txt"), encoding="utf-8").read()


def luau(client, model, source):
    return client.text("execute_luau", {"datamodel_type": model, "code": source})


def mouse(client, x, y, *steps):
    # The input tool counts from below the top bar; everything here counts from the top of the screen.
    if client.inset is None:
        client.inset = float(luau(client, "Client", "return game:GetService('GuiService'):GetGuiInset().Y"))
    y -= client.inset
    x += XOFF
    actions = [{"action": "moveTo", "x": x, "y": y}, {"action": "wait", "wait_time_ms": 60}]
    for step in steps:
        actions.append(step)
    return client.text("user_mouse_input", {"datamodel_type": "Client", "actions": actions})


def press(client, x, y, button="left"):
    return mouse(
        client,
        x,
        y,
        {"action": "mouseButtonDown", "mouse_button": button},
        {"action": "wait", "wait_time_ms": 70},
        {"action": "mouseButtonUp", "mouse_button": button},
    )


def run(client, line, outdir):
    word, _, rest = line.partition(" ")
    rest = rest.strip()
    if word == "wait":
        time.sleep(float(rest))
    elif word in ("shot", "look"):
        parts = rest.split()
        args = {"capture_id": parts[0], "datamodel_type": "Client"}
        if word == "look":
            args["camera_position"] = [float(v) for v in parts[1:4]]
            args["look_at_position"] = [float(v) for v in parts[4:7]]
        answer = client.call("screen_capture", args)
        if "error" in answer:
            print("  shot failed", answer["error"])
            return
        for part in answer["result"].get("content", []):
            if "data" in part:
                ext = {"image/png": "png", "image/jpeg": "jpg"}.get(part.get("mimeType"), "bin")
                with open(os.path.join(outdir, parts[0] + "." + ext), "wb") as handle:
                    handle.write(base64.b64decode(part["data"]))
                print("  shot", parts[0] + "." + ext)
            elif part.get("text"):
                print("  ", part["text"][:300])
    elif word == "ui":
        print(luau(client, "Client", UI.replace("FILTERVALUE", json.dumps(rest)).replace("FINDVALUE", "nil")))
    elif word == "tap":
        found = luau(client, "Client", UI.replace("FILTERVALUE", '""').replace("FINDVALUE", json.dumps(rest)))
        try:
            spot = json.loads(found)
        except ValueError:
            print("  NOT FOUND:", rest, "|", found[:300])
            return
        answer = press(client, spot["x"], spot["y"])
        print("  tap", rest, "at", spot["x"], spot["y"], "" if "uccess" in answer or not answer else answer[:200])
    elif word in ("click", "rclick", "move"):
        x, y = [float(v) for v in rest.split()]
        if word == "move":
            answer = mouse(client, x, y)
        else:
            answer = press(client, x, y, "right" if word == "rclick" else "left")
        if "uccess" not in answer:
            print("  ", answer[:200])
    elif word == "drag":
        x1, y1, x2, y2 = [float(v) for v in rest.split()[:4]]
        mouse(client, x1, y1)
        top = client.inset
        actions = [
            {"action": "moveTo", "x": x1 + XOFF, "y": y1 - top},
            {"action": "wait", "wait_time_ms": 60},
            {"action": "mouseButtonDown", "mouse_button": "left"},
            {"action": "wait", "wait_time_ms": 60},
        ]
        for i in range(1, 9):
            actions.append(
                {"action": "moveTo", "x": XOFF + x1 + (x2 - x1) * i / 8, "y": y1 + (y2 - y1) * i / 8 - top}
            )
            actions.append({"action": "wait", "wait_time_ms": 30})
        actions.append({"action": "mouseButtonUp", "mouse_button": "left"})
        answer = client.text("user_mouse_input", {"datamodel_type": "Client", "actions": actions})
        if "uccess" not in answer:
            print("  ", answer[:200])
    elif word == "scroll":
        x, y, way, count = rest.split()
        step = {"action": "scrollDown" if way == "down" else "scrollUp"}
        mouse(client, float(x), float(y), *([step] * int(count)))
    elif word == "key":
        answer = client.text(
            "user_keyboard_input", {"datamodel_type": "Client", "actions": [{"action": "keyPress", "key_code": rest}]}
        )
        if "uccess" not in answer:
            print("  ", answer[:200])
    elif word == "hold":
        name, seconds = rest.split()
        client.text(
            "user_keyboard_input",
            {
                "datamodel_type": "Client",
                "actions": [
                    {"action": "keyDown", "key_code": name},
                    {"action": "wait", "wait_time_ms": int(float(seconds) * 1000)},
                    {"action": "keyUp", "key_code": name},
                ],
            },
        )
    elif word == "text":
        client.text(
            "user_keyboard_input",
            {"datamodel_type": "Client", "actions": [{"action": "textInput", "text": rest}]},
        )
    elif word == "walk":
        x, y, z = [float(v) for v in rest.split()]
        print("  walk", client.text("character_navigation", {"datamodel_type": "Client", "x": x, "y": y, "z": z})[:200])
    elif word in ("client", "server", "edit"):
        print(luau(client, word.capitalize(), code(rest)))
    elif word == "console":
        lines = client.text("get_console_output", {}).splitlines()
        count = int(rest) if rest else 25
        print("\n".join(lines[-count:]))
    elif word in ("play", "stop"):
        print(" ", client.text("start_stop_play", {"is_start": word == "play"})[:200])
    elif word == "rec":
        print(client.text("video_capture", {"datamodel_type": "Client", "is_start": rest == "start"})[:1500])
    elif word == "cam":
        n = [float(v) for v in rest.split()]
        print(luau(client, "Client", "workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(%f,%f,%f), Vector3.new(%f,%f,%f)) return 'cam'" % tuple(n)))
    elif word == "state":
        print(client.text("get_studio_state", {}))
    else:
        print("?", line)


def main():
    outdir = sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    if sys.argv[1] == "-":
        lines = [part.strip() for part in sys.argv[3].split(";;")]
    else:
        with open(sys.argv[1], encoding="utf-8") as handle:
            lines = [part.rstrip("\n") for part in handle]
    client = Client()
    if not client.ident:
        print("Studio with the project is not connected")
        return
    try:
        for line in lines:
            line = line.strip()
            if line and not line.startswith("#"):
                started = time.time()
                if not line.startswith(("shot", "wait")):
                    print("> %s" % line[:110])
                run(client, line, outdir)
                spent = time.time() - started
                if spent > 8:
                    print("  (%.0f s)" % spent)
        print("total %.0f s" % (time.time() - START))
    finally:
        client.close()


main()
