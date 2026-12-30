package scenes;

import openfl.display.CapsStyle;
import openfl.display.LineScaleMode;

/**
	How lines end: each style of caps, thick and thin, also of lines without a length.
**/
class LineCaps extends Cells
{
	public function new()
	{
		super(3, 2);

		var styles = [CapsStyle.NONE, CapsStyle.ROUND, CapsStyle.SQUARE];

		for (style in styles)
		{
			addShape(function(graphics)
			{
				graphics.lineStyle(12, 0x3060A0, 1, false, LineScaleMode.NORMAL, style);
				graphics.moveTo(-18, -20);
				graphics.lineTo(18, -20);
				graphics.moveTo(-14, 20);
				graphics.lineTo(14, 2);
				graphics.lineStyle(1, 0xE00000);
				graphics.moveTo(-18, -20);
				graphics.lineTo(18, -20);
			});
		}

		for (style in styles)
		{
			addShape(function(graphics)
			{
				graphics.lineStyle(5, 0x206020, 1, false, LineScaleMode.NORMAL, style);
				graphics.moveTo(-20, -24);
				graphics.curveTo(0, 10, 20, -24);
				graphics.moveTo(-20, 10);
				graphics.lineTo(-10, 26);
				graphics.lineTo(0, 10);
				graphics.moveTo(16, 18);
				graphics.lineTo(16, 18);
			});
		}
	}
}
