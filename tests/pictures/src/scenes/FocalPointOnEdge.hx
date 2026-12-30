package scenes;

import openfl.display.GradientType;
import openfl.display.InterpolationMethod;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;

/**
	Radial gradients whose first color is on the edge of the circle, or beyond it, which is the same.
**/
class FocalPointOnEdge extends Cells
{
	public function new()
	{
		super(3, 1);

		for (focalPoint in [1.0, -1.0, 1.5])
		{
			addShape(function(graphics)
			{
				var matrix = new Matrix();
				matrix.createGradientBox(44, 44, focalPoint > 1 ? Math.PI / 4 : 0, -22, -22);
				graphics.beginGradientFill(GradientType.RADIAL, [0xFFFFFF, 0x40A0E0, 0x102040], [1, 1, 1], [0, 130, 255], matrix, SpreadMethod.PAD,
					InterpolationMethod.RGB, focalPoint);
				graphics.drawRect(-30, -60, 60, 120);
			});
		}
	}
}
