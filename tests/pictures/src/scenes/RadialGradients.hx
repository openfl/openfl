package scenes;

import openfl.display.GradientType;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;

/**
	Radial gradients, round and as turned ellipses, with each spread method.
**/
class RadialGradients extends Cells
{
	public function new()
	{
		super(3, 2);

		for (isTurned in [false, true])
		{
			for (spread in [SpreadMethod.PAD, SpreadMethod.REFLECT, SpreadMethod.REPEAT])
			{
				addShape(function(graphics)
				{
					var matrix = new Matrix();
					matrix.createGradientBox(isTurned ? 40 : 26, isTurned ? 16 : 26, isTurned ? 0.6 : 0, isTurned ? -20 : -13, isTurned ? -8 : -13);
					graphics.beginGradientFill(GradientType.RADIAL, [0xFFFFFF, 0xE0A030, 0x602080], [1, 1, 1], [0, 120, 255], matrix, spread);
					graphics.drawRect(-30, -34, 60, 68);
				});
			}
		}
	}
}
