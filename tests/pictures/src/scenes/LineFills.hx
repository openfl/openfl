package scenes;

import openfl.display.GradientType;
import openfl.display.Graphics;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;

/**
	Lines with gradients and bitmaps.
**/
class LineFills extends Cells
{
	public function new()
	{
		super(3, 2);

		var matrix = new Matrix();
		matrix.createGradientBox(56, 60, 0, -28, -30);

		addShape(function(graphics)
		{
			graphics.lineStyle(10);
			graphics.lineGradientStyle(GradientType.LINEAR, [0xE03030, 0x3050E0], [1, 1], [0, 255], matrix);
			drawWave(graphics);
		});

		addShape(function(graphics)
		{
			graphics.lineStyle(10);
			graphics.lineGradientStyle(GradientType.RADIAL, [0xF0F040, 0x208040], [1, 1], [0, 255], matrix);
			graphics.drawCircle(0, 0, 22);
		});

		var small = new Matrix();
		small.createGradientBox(10, 10, Math.PI / 4, 0, 0);
		addShape(function(graphics)
		{
			graphics.lineStyle(8);
			graphics.lineGradientStyle(GradientType.LINEAR, [0x000000, 0xFFFFFF], [1, 0.2], [0, 255], small, SpreadMethod.REFLECT);
			graphics.drawRect(-22, -26, 44, 52);
		});

		var photo = Photo.create(16, 16);
		addShape(function(graphics)
		{
			graphics.lineStyle(12);
			graphics.lineBitmapStyle(photo, new Matrix(1, 0, 0, 1, -28, -30));
			drawWave(graphics);
		});

		addShape(function(graphics)
		{
			graphics.lineStyle(12);
			graphics.lineBitmapStyle(photo, new Matrix(1.5, 0, 0, 1.5, 0, 0), true, true);
			graphics.drawEllipse(-20, -24, 40, 48);
		});

		addShape(function(graphics)
		{
			var turned = new Matrix();
			turned.rotate(Math.PI / 6);
			graphics.lineStyle(14);
			graphics.lineBitmapStyle(photo, turned, true, true);
			graphics.moveTo(-20, 20);
			graphics.lineTo(20, -20);
		});
	}

	private static function drawWave(graphics:Graphics):Void
	{
		graphics.moveTo(-22, 10);
		graphics.curveTo(-10, -40, 0, 0);
		graphics.curveTo(10, 40, 22, -10);
	}
}
