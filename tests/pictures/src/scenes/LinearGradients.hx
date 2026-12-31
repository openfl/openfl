package scenes;

import openfl.display.GradientType;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;

/**
	Linear gradients in a box that is smaller than the shape: each spread method, turned, and with colors that are unevenly spread.
**/
class LinearGradients extends Cells
{
	public function new()
	{
		super(3, 3);

		var spreads = [SpreadMethod.PAD, SpreadMethod.REFLECT, SpreadMethod.REPEAT];

		for (angle in [0, 0.7])
		{
			for (spread in spreads)
			{
				addGradient([0xE03030, 0xF0E060, 0x3050C0], [0, 128, 255], angle, spread);
			}
		}

		addGradient([0x000000, 0xFFFFFF], [100, 150], 0, SpreadMethod.PAD);
		addGradient([0xFF0000, 0x00FF00, 0x00FF00, 0x0000FF], [0, 60, 200, 255], Math.PI / 2, SpreadMethod.PAD);
		// Two colors at one place have a hard edge between them
		addGradient([0x40C0C0, 0x40C0C0, 0xC04080, 0xC04080], [0, 128, 128, 255], 2.4, SpreadMethod.PAD);
	}

	private function addGradient(colors:Array<Color>, ratios:Array<Int>, angle:Float, spread:SpreadMethod):Void
	{
		addShape(function(graphics)
		{
			var matrix = new Matrix();
			matrix.createGradientBox(24, 24, angle, -12, -12);
			graphics.beginGradientFill(GradientType.LINEAR, colors, [for (color in colors) 1.0], ratios, matrix, spread);
			graphics.drawRect(-31, -22, 62, 44);
		});
	}
}
