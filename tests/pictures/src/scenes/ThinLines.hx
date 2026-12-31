package scenes;


/**
	Lines of a pixel and less, on whole pixels and between them, half transparent, and in a scaled object.
**/
class ThinLines extends Cells
{
	public function new()
	{
		super(3, 2);

		addLines(0, 0, 1);
		addLines(1, 0, 1);
		addLines(1, 0.5, 1);
		addLines(0.5, 0, 1);
		addLines(1, 0.5, 0.5);

		var shape = addShape(function(graphics)
		{
			graphics.lineStyle(0, 0x000000);
			graphics.drawRect(-8, -9, 7, 7);
			graphics.lineStyle(1, 0xC00000);
			graphics.drawRect(1, -9, 7, 7);
			graphics.lineStyle(0.3, 0x0000C0);
			graphics.moveTo(-8, 2);
			graphics.lineTo(8, 8);
		});
		shape.scaleX = shape.scaleY = 3;
	}

	private function addLines(thickness:Float, offset:Float, alpha:Float):Void
	{
		addShape(function(graphics)
		{
			graphics.lineStyle(thickness, 0x000000, alpha);
			for (i in 0...4)
			{
				graphics.moveTo(-26 + offset, -30 + i * 6 + offset);
				graphics.lineTo(26 + offset, -30 + i * 6 + offset);
				graphics.moveTo(-26 + i * 6 + offset, -4 + offset);
				graphics.lineTo(-26 + i * 6 + offset, 30 + offset);
			}
			graphics.moveTo(4, -2);
			graphics.lineTo(26, 10);
			graphics.moveTo(4, 30);
			graphics.lineTo(12, 0);
			graphics.drawCircle(18, 20, 8);
		});
	}
}
