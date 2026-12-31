package scenes;

import openfl.display.Bitmap;
import openfl.display.GradientType;
import openfl.geom.Matrix;

/**
	Gradients with alphas, over a picture and over nothing.
**/
class TransparentGradients extends Cells
{
	public function new()
	{
		super(3, 2);

		var bitmap = new Bitmap(Photo.create(Scenes.WIDTH, 75));
		addChild(bitmap);

		addGradient(GradientType.LINEAR, [0xFFFFFF, 0xFFFFFF], [1, 0]);
		addGradient(GradientType.LINEAR, [0xFF0000, 0x0000FF], [0, 1]);
		addGradient(GradientType.RADIAL, [0x000000, 0xFFFF00, 0x000000], [0, 0.5, 1]);
		addGradient(GradientType.LINEAR, [0xFF0000, 0x00FF00], [1, 0]);
		addGradient(GradientType.LINEAR, [0x2040C0, 0x2040C0], [0.2, 0.8]);
		addGradient(GradientType.RADIAL, [0xE08020, 0x208040], [1, 0]);
	}

	private function addGradient(type:GradientType, colors:Array<Color>, alphas:Array<Float>):Void
	{
		addShape(function(graphics)
		{
			var matrix = new Matrix();
			matrix.createGradientBox(56, 60, 0, -28, -30);
			var ratios = [for (i in 0...colors.length) Std.int(i * 255 / (colors.length - 1))];
			graphics.beginGradientFill(type, colors, alphas, ratios, matrix);
			graphics.drawRect(-28, -30, 56, 60);
		});
	}
}
