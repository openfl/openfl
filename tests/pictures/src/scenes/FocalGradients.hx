package scenes;

import openfl.display.GradientType;
import openfl.display.InterpolationMethod;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;

/**
	Radial gradients whose first color is not in the middle.
**/
class FocalGradients extends Cells
{
	public function new()
	{
		super(3, 2);

		addGradient(0.5, 0, 0x102040);
		addGradient(-0.9, 0, 0x102040);
		addGradient(0.95, 0, 0x102040);
		addGradient(0.6, Math.PI / 2, 0x602020);
		addGradient(0.75, 2.2, 0x602020);
		addGradient(-0.3, -0.8, 0x602020);
	}

	private function addGradient(focalPoint:Float, angle:Float, color:Color):Void
	{
		addShape(function(graphics)
		{
			var matrix = new Matrix();
			matrix.createGradientBox(56, 56, angle, -28, -28);
			graphics.beginGradientFill(GradientType.RADIAL, [0xFFFFFF, 0x40A0E0, color], [1, 1, 1], [0, 130, 255], matrix, SpreadMethod.PAD,
				InterpolationMethod.RGB, focalPoint);
			graphics.drawRect(-30, -34, 60, 68);
		});
	}
}
