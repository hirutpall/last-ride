class_name Track
extends RefCounted
## Turns "metres along the road" into a 3D position.
##
## The road starts at the world origin and runs forward along -Z
## (Godot's forward direction).
##   distance : metres from the start of the road (0 to 750).
##   side     : metres to the LEFT of the road centre line. Shops and
##              pull-offs are on the left, because Bengaluru traffic keeps
##              left. Use a negative number for the right-hand side.
##   height   : metres above the road surface.


static func point(distance: float, side: float = 0.0, height: float = 0.0) -> Vector3:
	return Vector3(-side, height, -distance)
