// TODO(Tafe): Handle this by the animation controller.

atom/movable/proc/shake(strength = 2, times = 6)
	var/matrix
		left = matrix().Translate(-strength,0)
		right = matrix().Translate(strength,0)
	animate(src, transform=left, time=0.5, loop=times)
	animate(transform=right, time=0.5)
	animate(transform=matrix(), time=0.5)