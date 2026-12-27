--!strict
-- What the player is doing with the pointer, for the controllers that share it. While `building` is on, a studio is
-- in their hand (BuildController) and nobody else reacts to presses or moves the camera. While `scene` is on, the opening
-- of a case has the camera (CaseScene).
return { building = false, scene = false }
