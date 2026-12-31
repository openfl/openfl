package scenes;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.IBitmapDrawable;
import openfl.display.Sprite;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;

/**
	What BitmapData.draw() makes of objects: moved, turned, smoothed, clipped, with a color transform and with a blend mode.
**/
class Drawings extends Cells
{
	public function new()
	{
		super(3, 2);

		var sprite = new Sprite();
		sprite.graphics.beginFill(0x4080D0);
		sprite.graphics.drawRoundRect(0, 0, 40, 40, 16, 16);
		sprite.graphics.beginFill(0xF0C040, 0.7);
		sprite.graphics.drawCircle(30, 30, 14);
		// Where it is, and that it is turned, doesn't count
		sprite.x = 500;
		sprite.rotation = 45;

		addDrawing(sprite, new Matrix(1, 0, 0, 1, 6, 8));
		addDrawing(sprite, new Matrix(0.8, 0.6, -0.6, 0.8, 26, 4), new ColorTransform(1, 0.5, 0.5, 0.8, 60, 0, 0, 0));
		addDrawing(sprite, new Matrix(1.2, 0, 0, 1.4, 4, 4), null, BlendMode.MULTIPLY);

		var photo = Photo.create(20, 20);
		addDrawing(photo, new Matrix(2, 0, 0, 3, 8, 4), null, null, new Rectangle(14, 10, 30, 40));
		addDrawing(photo, new Matrix(1.6, 1.2, -1.2, 1.6, 26, 6), null, null, null, true);
		addDrawing(photo, new Matrix(2.4, 0, 0, 3, 4, 4), new ColorTransform(1, 1, 1, 0.5), BlendMode.DIFFERENCE);
	}

	private function addDrawing(source:IBitmapDrawable, matrix:Matrix, colorTransform:ColorTransform = null, blendMode:BlendMode = null,
			clipRect:Rectangle = null, smoothing:Bool = false):Void
	{
		var bitmapData = new BitmapData(56, 68, true, 0xFFD0E0D0);
		bitmapData.fillRect(new Rectangle(0, 0, 28, 34), 0x80806040);
		bitmapData.draw(source, matrix, colorTransform, blendMode, clipRect, smoothing);
		var bitmap = new Bitmap(bitmapData);
		bitmap.x = -28;
		bitmap.y = -34;
		var parent = new Sprite();
		parent.addChild(bitmap);
		add(parent);
	}
}
