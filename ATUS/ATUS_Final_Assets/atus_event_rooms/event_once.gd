extends AnimatedSprite2D

# 방 이벤트가 시작될 때 호출하는 함수. 같은 방에서 중복 재생을 막는다.
var activated := false

func activate() -> void:
	if activated:
		return
	activated = true
	play(&"activate")
