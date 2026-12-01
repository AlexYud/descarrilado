extends RefCounted
class_name TowerPhotoDriver

## Plays the playable part of the signal tower's cinematic like a player would, for the tests that run the whole of it (`TowerCameraSequence`): while the camera is up it puts the lit window in the middle and presses the shutter
## after a moment (the first photograph: it holds the window until the house has put its lights on, and then presses; the third is the dark house: the shutter is pressed all the same and the vision follows); while the print is turned in the hands it turns
## it a little and, when the picture is all there, closes the inspection. `ctx` is a dictionary the caller keeps between calls.

static func step(seq: TowerCameraSequence, player: Node, ctx: Dictionary, dt: float) -> void:
	match seq.stage:
		TowerCameraSequence.Stage.AIMING:
			ctx["look_time"] = 0.0
			seq.aim_offset = Vector2(2.0, 1.0)
			ctx["aim_time"] = float(ctx.get("aim_time", 0.0)) + dt
			if float(ctx["aim_time"]) > 0.8 and seq.can_shoot():
				ctx["aim_time"] = 0.0
				seq.press_shutter()
		TowerCameraSequence.Stage.INSPECTING:
			ctx["aim_time"] = 0.0
			var controller: PlayerInspectController = player.inspect_controller as PlayerInspectController
			if controller == null or controller.state != PlayerInspectController.InspectState.VIEWING:
				return

			ctx["look_time"] = float(ctx.get("look_time", 0.0)) + dt
			if bool(ctx.get("tilt", true)):
				# The mouse drags the print round (the inspection's own input).
				if not controller.is_dragging:
					var press: InputEventMouseButton = InputEventMouseButton.new()
					press.button_index = MOUSE_BUTTON_LEFT
					press.pressed = true
					controller.handle_input(press)
				var drag: InputEventMouseMotion = InputEventMouseMotion.new()
				drag.relative = Vector2(5.0, 0.0)
				controller.handle_input(drag)
			if seq.get_shown() >= 0.9 and float(ctx["look_time"]) > 1.0:
				if controller.is_dragging:
					var release: InputEventMouseButton = InputEventMouseButton.new()
					release.button_index = MOUSE_BUTTON_LEFT
					release.pressed = false
					controller.handle_input(release)
				controller.close(false)
		_:
			ctx["aim_time"] = 0.0
