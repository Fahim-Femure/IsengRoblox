--!strict
-- How a client holds its arms, legs and head at one moment (D31): standing, walking, playing, sitting. Figures are
-- made of parts named after the R15 limbs, with the feet at the origin and the front at -Z; NpcController puts them in
-- place. The imported ones all have the same joints (art/concept: R15 proportions, 5 studs tall); a special band out of
-- plain parts has its own measures for everybody, and ways to play that fit what they play (D75).
export type Rig = {
	neck: Vector3,
	waist: Vector3,
	shoulder: Vector3, -- of the right arm; the left one mirrors it, like the other three
	elbow: Vector3,
	hip: Vector3,
	knee: Vector3,
	seat: number, -- studs the hips go down onto a sofa or a stool (server/lib/Lounge)
	floats: number, -- studs over the ground; 0 for who has feet
}

local SEAT = 1.05 -- how high a sofa or a stool is
local STEPS = 0.72 -- swing of the legs per stud
local USUAL: Rig = {
	neck = Vector3.new(0, 4.02, 0),
	waist = Vector3.new(0, 2.35, 0),
	shoulder = Vector3.new(1.5, 3.85, 0),
	elbow = Vector3.new(1.5, 3.02, 0),
	hip = Vector3.new(0.5, 1.98, 0),
	knee = Vector3.new(0.5, 0.97, 0),
	seat = 0.93,
	floats = 0,
}

-- How somebody in a special band plays, by the device they stand at.
local ACTS: { [string]: string } = {
	drum_kit = "drums",
	keyboard = "keys",
	piano = "keys",
	synth = "keys",
	controller = "keys",
	mic_dynamic = "sing",
	mic_condenser = "sing",
}

local Pose = {}

-- What art/bands/people.py writes: neck, waist, shoulder (across, up), elbow, hip (across, up), knee, floats.
function Pose.rig(text: string): Rig
	local n: { number } = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(n, tonumber(word) or 0)
	end
	assert(#n == 9, "a rig has nine numbers: " .. text)
	return {
		neck = Vector3.new(0, n[1], 0),
		waist = Vector3.new(0, n[2], 0),
		shoulder = Vector3.new(n[3], n[4], 0),
		elbow = Vector3.new(n[3], n[5], 0),
		hip = Vector3.new(n[6], n[7], 0),
		knee = Vector3.new(n[6], n[8], 0),
		seat = math.max(0, n[7] - SEAT),
		floats = n[9],
	}
end

local function around(joint: Vector3, x: number, y: number, z: number): CFrame
	return CFrame.new(joint) * CFrame.Angles(x, y, z) * CFrame.new(-joint)
end

-- An arm that is lifted first and then swung to the side.
local function swung(joint: Vector3, side: number, x: number, z: number): CFrame
	return CFrame.new(joint) * CFrame.Angles(0, side, 0) * CFrame.Angles(x, 0, z) * CFrame.new(-joint)
end

local function mirrored(joint: Vector3, side: number): Vector3
	return Vector3.new(joint.X * side, joint.Y, joint.Z)
end

-- Joint transforms for one moment. Positive X rotation swings a limb forward (-Z). `stride`: studs
-- walked so far, nil while standing. `phase`: makes every figure move in its own time; `seated`: 0..1. `photo`:
-- 0..1, holds a phone up in front of the face with both hands. `rig`: the measures of somebody in a special band.
function Pose.at(
	phase: number,
	seated: number,
	now: number,
	playing: boolean,
	plays: string?,
	stride: number?,
	photo: number?,
	rig: Rig?
): { [string]: CFrame }
	local j = rig or USUAL
	local act = if rig
		then ACTS[plays or ""]
		elseif plays == "drum_kit" then "drums"
		elseif plays == "keyboard" then "keys"
		else nil
	local t = now + phase
	local armL, armR, elbowL, elbowR, legL, legR, kneeL, kneeR = 0, 0, 0.05, 0.05, 0, 0, 0, 0
	local spread = if rig then 0.09 else 0.04
	local body = CFrame.new(0, math.sin(t * 1.8) * 0.02, 0)
	local head = around(j.neck, 0, math.sin(t * 0.55) * 0.25, 0)
	if stride then
		local s = math.sin(stride * STEPS)
		legL, legR, armL, armR = s * 0.55, -s * 0.55, -s * 0.45, s * 0.45
		kneeL, kneeR = -math.max(0, -s) * 0.6, -math.max(0, s) * 0.6
		body = CFrame.new(0, math.abs(s) * 0.08, 0)
		head = CFrame.identity
		if j.floats > 0 then -- it leans into the way and lets its arms trail
			armL, armR = -0.35 + s * 0.06, -0.35 - s * 0.06
			body = around(j.waist, -0.16, 0, 0)
			head = around(j.neck, 0.1, 0, 0)
		end
	elseif playing and act == "drums" then
		local beat = t * 8.4
		armL, elbowL = 0.75 + math.sin(beat) * 0.3, 0.9 + math.sin(beat) * 0.35
		armR, elbowR = 0.75 - math.sin(beat) * 0.3, 0.9 - math.sin(beat) * 0.35
		body = CFrame.new(0, math.abs(math.sin(beat / 2)) * 0.04, 0)
		head = around(j.neck, -0.05 + math.sin(beat / 2) * 0.12, 0, 0)
	elseif playing and act == "keys" then
		local beat = t * 4.2
		armL, elbowL = 0.7, 0.85 + math.sin(beat * 1.5) * 0.14
		armR, elbowR = 0.7, 0.85 + math.sin(beat * 2 + 1) * 0.14
		body = around(j.waist, 0, math.sin(beat * 0.5) * 0.1, 0)
		head = around(j.neck, -0.12 + math.sin(beat) * 0.06, 0, 0)
	elseif playing and act == "sing" then
		-- One hand at the microphone; the other goes up on the long notes, and they take turns.
		local beat = t * 2.1
		local left = math.clamp(math.sin(t * 0.42) * 4, -1, 1) * 0.5 + 0.5
		local high = 1.5 + math.sin(beat) * 0.22
		armL, elbowL = 0.62 + (high - 0.62) * left, 1.55 - 1.15 * left
		armR, elbowR = high + (0.62 - high) * left, 0.4 + 1.15 * left
		spread = 0.09 + 0.16
		body = CFrame.new(0, math.abs(math.sin(beat)) * 0.06, 0)
			* around(j.waist, 0, math.sin(beat * 0.5) * 0.14, math.sin(beat) * 0.035)
		head = around(j.neck, 0.1 + math.sin(beat * 2) * 0.07, math.sin(t * 0.8) * 0.16, 0)
	elseif playing then
		local beat = t * 4.2
		armL, elbowL = 0.65 + math.sin(beat * 0.5) * 0.06, 1.15
		armR, elbowR = 0.45, 1.05 + math.sin(beat * 2) * 0.28
		body = CFrame.new(0, math.abs(math.sin(beat)) * 0.05, 0)
			* around(j.waist, 0, math.sin(beat * 0.5) * 0.08, 0)
		head = around(j.neck, -0.08 + math.sin(beat) * 0.1, 0, 0)
	else
		armL, armR = math.sin(t * 1.8) * 0.04, -math.sin(t * 1.8) * 0.04
	end
	local up = photo or 0
	if up > 0 then
		local shake = math.sin(t * 2.3) * 0.03
		armL, armR = armL + (0.75 + shake - armL) * up, armR + (0.75 + shake - armR) * up
		elbowL, elbowR = elbowL + (1.75 - elbowL) * up, elbowR + (1.75 - elbowR) * up
		head = head:Lerp(around(j.neck, 0.04, math.sin(t * 0.9) * 0.05, 0), up)
	end
	if j.floats > 0 then -- up and down on the spot, and over a seat instead of onto it
		body = CFrame.new(0, math.sin(t * 1.3) * 0.12 + seated * 0.7, 0) * body
		seated = 0
	end
	-- The figure's left is -X (it faces -Z).
	local upperL = body * swung(mirrored(j.shoulder, -1), -0.75 * up, armL, -spread)
	local upperR = body * swung(j.shoulder, 0.35 * up, armR, spread)
	local lowerL = upperL * around(mirrored(j.elbow, -1), elbowL, 0, 0)
	local lowerR = upperR * around(j.elbow, elbowR, 0, 0)
	local thighL = around(mirrored(j.hip, -1), legL, 0, 0)
	local thighR = around(j.hip, legR, 0, 0)
	local shinL = thighL * around(mirrored(j.knee, -1), kneeL, 0, 0)
	local shinR = thighR * around(j.knee, kneeR, 0, 0)
	-- Sitting: thighs forward, shins down, hands on the lap. One in three looks at a phone, one taps a foot.
	local k = seated
	if k > 0 then
		local habit = math.floor(phase * 7) % 3
		local lean = around(j.waist, -0.1 * k, 0, 0)
		local lift, bend, turn = 0.42, 0.75, math.sin(t * 0.5) * 0.45
		local nod, tap = math.sin(t * 0.9) * 0.05, 0
		if habit == 1 then
			lift, bend, turn, nod = 0.62, 1.35, math.sin(t * 0.3) * 0.08, -0.32
		elseif habit == 2 then
			tap = math.max(0, math.sin(t * 7)) * 0.16
			nod = math.sin(t * 7) * 0.06
		end
		body = CFrame.new(0, math.sin(t * 1.6) * 0.015, 0) * lean
		head = around(j.neck, nod * k, turn * k, 0)
		upperL = body * around(mirrored(j.shoulder, -1), lift * k, 0, 0.1 * k - spread)
		upperR = body * around(j.shoulder, lift * k, 0, spread - 0.1 * k)
		lowerL = upperL * around(mirrored(j.elbow, -1), bend * k, 0, 0)
		lowerR = upperR * around(j.elbow, bend * k, 0, 0)
		thighL = around(mirrored(j.hip, -1), 1.5 * k, 0, 0)
		thighR = around(j.hip, (1.5 + tap) * k, 0, 0)
		shinL = thighL * around(mirrored(j.knee, -1), -1.45 * k, 0, 0)
		shinR = thighR * around(j.knee, -1.45 * k, 0, 0)
		local down = CFrame.new(0, -j.seat * k, 0)
		body = down * body
		upperL, upperR, lowerL, lowerR = down * upperL, down * upperR, down * lowerL, down * lowerR
		thighL, thighR, shinL, shinR = down * thighL, down * thighR, down * shinL, down * shinR
	end
	return {
		Head = body * head,
		UpperTorso = body,
		LowerTorso = body,
		Tag = body, -- over the hat: what the name of somebody in a special band hangs on
		LeftUpperArm = upperL,
		LeftLowerArm = lowerL,
		LeftHand = lowerL,
		RightUpperArm = upperR,
		RightLowerArm = lowerR,
		RightHand = lowerR,
		Phone = lowerR,
		LeftUpperLeg = thighL,
		LeftLowerLeg = shinL,
		LeftFoot = shinL,
		RightUpperLeg = thighR,
		RightLowerLeg = shinR,
		RightFoot = shinR,
	}
end

return Pose
