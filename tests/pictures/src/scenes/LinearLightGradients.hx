package scenes;

import openfl.display.GradientType;
import openfl.display.InterpolationMethod;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;

/**
	Gradients whose colors are mixed as light is, with InterpolationMethod.LINEAR_RGB.
**/
class LinearLightGradients extends Cells
{
	public function new()
	{
		super(3, 1);

		addGradient(GradientType.LINEAR, [0xFF0000, 0x00FF00]);
		addGradient(GradientType.LINEAR, [0x000000, 0xFFFFFF]);
		addGradient(GradientType.RADIAL, [0xFFE080, 0x203080]);
	}

	private function addGradient(type:GradientType, colors:Array<Color>):Void
	{
		addShape(function(graphics)
		{
			var matrix = new Matrix();
			matrix.createGradientBox(56, 130, 0, -28, -65);
			graphics.beginGradientFill(type, colors, [1, 1], [0, 255], matrix, SpreadMethod.PAD, InterpolationMethod.LINEAR_RGB);
			graphics.drawRect(-28, -65, 56, 130);
		});
	}
}
