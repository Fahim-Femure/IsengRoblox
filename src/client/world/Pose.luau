--!strict
-- How a client holds its arms, legs and head at one moment (D31): standing, walking, playing, sitting. Figures are
-- 15 separate meshes with the feet at the origin and the front at -Z; NpcController puts them in place.
-- Joint positions in the figure (art/concept: R15 proportions, 5 studs tall).
local NECK = Vector3.new(0, 4.02, 0)
local WAIST = Vector3.new(0, 2.35, 0)
local SHOULDER, ELBOW = Vector3.new(1.5, 3.85, 0), Vector3.new(1.5, 3.02, 0)
local HIP, KNEE = Vector3.new(0.5, 1.98, 0), Vector3.new(0.5, 0.97, 0)
local STEPS = 0.72 -- swing of the legs per stud
local SIT_DOWN = 0.93 -- studs the hips go down onto a sofa or a stool (server/lib/Lounge)

local Pose = {}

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
-- 0..1, holds a phone up in front of the face with both hands.
function Pose.at(
	phase: number,
	seated: number,
	now: number,
	playing: boolean,
	plays: string?,
	stride: number?,
	photo: number?
): { [string]: CFrame }
	local t = now + phase
	local armL, armR, elbowL, elbowR, legL, legR, kneeL, kneeR = 0, 0, 0.05, 0.05, 0, 0, 0, 0
	local spread = 0.04
	local body = CFrame.new(0, math.sin(t * 1.8) * 0.02, 0)
	local head = around(NECK, 0, math.sin(t * 0.55) * 0.25, 0)
	if stride then
		local s = math.sin(stride * STEPS)
		legL, legR, armL, armR = s * 0.55, -s * 0.55, -s * 0.45, s * 0.45
		kneeL, kneeR = -math.max(0, -s) * 0.6, -math.max(0, s) * 0.6
		body = CFrame.new(0, math.abs(s) * 0.08, 0)
		head = CFrame.identity
	elseif playing and plays == "drum_kit" then
		local beat = t * 8.4
		armL, elbowL = 0.75 + math.sin(beat) * 0.3, 0.9 + math.sin(beat) * 0.35
		armR, elbowR = 0.75 - math.sin(beat) * 0.3, 0.9 - math.sin(beat) * 0.35
		body = CFrame.new(0, math.abs(math.sin(beat / 2)) * 0.04, 0)
		head = around(NECK, -0.05 + math.sin(beat / 2) * 0.12, 0, 0)
	elseif playing and plays == "keyboard" then
		local beat = t * 4.2
		armL, elbowL = 0.7, 0.85 + math.sin(beat * 1.5) * 0.14
		armR, elbowR = 0.7, 0.85 + math.sin(beat * 2 + 1) * 0.14
		body = around(WAIST, 0, math.sin(beat * 0.5) * 0.1, 0)
		head = around(NECK, -0.12 + math.sin(beat) * 0.06, 0, 0)
	elseif playing then
		local beat = t * 4.2
		armL, elbowL = 0.65 + math.sin(beat * 0.5) * 0.06, 1.15
		armR, elbowR = 0.45, 1.05 + math.sin(beat * 2) * 0.28
		body = CFrame.new(0, math.abs(math.sin(beat)) * 0.05, 0)
			* around(WAIST, 0, math.sin(beat * 0.5) * 0.08, 0)
		head = around(NECK, -0.08 + math.sin(beat) * 0.1, 0, 0)
	else
		armL, armR = math.sin(t * 1.8) * 0.04, -math.sin(t * 1.8) * 0.04
	end
	local up = photo or 0
	if up > 0 then
		local shake = math.sin(t * 2.3) * 0.03
		armL, armR = armL + (0.75 + shake - armL) * up, armR + (0.75 + shake - armR) * up
		elbowL, elbowR = elbowL + (1.75 - elbowL) * up, elbowR + (1.75 - elbowR) * up
		head = head:Lerp(around(NECK, 0.04, math.sin(t * 0.9) * 0.05, 0), up)
	end
	-- The figure's left is -X (it faces -Z).
	local upperL = body * swung(mirrored(SHOULDER, -1), -0.75 * up, armL, -spread)
	local upperR = body * swung(SHOULDER, 0.35 * up, armR, spread)
	local lowerL = upperL * around(mirrored(ELBOW, -1), elbowL, 0, 0)
	local lowerR = upperR * around(ELBOW, elbowR, 0, 0)
	local thighL = around(mirrored(HIP, -1), legL, 0, 0)
	local thighR = around(HIP, legR, 0, 0)
	local shinL = thighL * around(mirrored(KNEE, -1), kneeL, 0, 0)
	local shinR = thighR * around(KNEE, kneeR, 0, 0)
	-- Sitting: thighs forward, shins down, hands on the lap. One in three looks at a phone, one taps a foot.
	local k = seated
	if k > 0 then
		local habit = math.floor(phase * 7) % 3
		local lean = around(WAIST, -0.1 * k, 0, 0)
		local lift, bend, turn = 0.42, 0.75, math.sin(t * 0.5) * 0.45
		local nod, tap = math.sin(t * 0.9) * 0.05, 0
		if habit == 1 then
			lift, bend, turn, nod = 0.62, 1.35, math.sin(t * 0.3) * 0.08, -0.32
		elseif habit == 2 then
			tap = math.max(0, math.sin(t * 7)) * 0.16
			nod = math.sin(t * 7) * 0.06
		end
		body = CFrame.new(0, math.sin(t * 1.6) * 0.015, 0) * lean
		head = around(NECK, nod * k, turn * k, 0)
		upperL = body * around(mirrored(SHOULDER, -1), lift * k, 0, 0.1 * k - spread)
		upperR = body * around(SHOULDER, lift * k, 0, spread - 0.1 * k)
		lowerL = upperL * around(mirrored(ELBOW, -1), bend * k, 0, 0)
		lowerR = upperR * around(ELBOW, bend * k, 0, 0)
		thighL = around(mirrored(HIP, -1), 1.5 * k, 0, 0)
		thighR = around(HIP, (1.5 + tap) * k, 0, 0)
		shinL = thighL * around(mirrored(KNEE, -1), -1.45 * k, 0, 0)
		shinR = thighR * around(KNEE, -1.45 * k, 0, 0)
		local down = CFrame.new(0, -SIT_DOWN * k, 0)
		body = down * body
		upperL, upperR, lowerL, lowerR = down * upperL, down * upperR, down * lowerL, down * lowerR
		thighL, thighR, shinL, shinR = down * thighL, down * thighR, down * shinL, down * shinR
	end
	return {
		Head = body * head,
		UpperTorso = body,
		LowerTorso = body,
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
