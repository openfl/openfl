package scenes;

import openfl.display.Shape;

/**
	An arrow with its middle at 0, 0, and a mark that tells its upper side from its lower one.
**/
class Arrow extends Shape
{
	public function new()
	{
		super();

		graphics.lineStyle(2, 0x203040);
		graphics.beginFill(0x40A0E0);
		graphics.moveTo(-20, -6);
		graphics.lineTo(4, -6);
		graphics.lineTo(4, -14);
		graphics.lineTo(20, 0);
		graphics.lineTo(4, 14);
		graphics.lineTo(4, 6);
		graphics.lineTo(-20, 6);
		graphics.lineTo(-20, -6);
		graphics.endFill();
		graphics.lineStyle();
		graphics.beginFill(0xE04040);
		graphics.drawRect(-16, -4, 8, 4);
	}
}
