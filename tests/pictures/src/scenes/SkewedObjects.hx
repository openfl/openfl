package scenes;

import openfl.display.Bitmap;
import openfl.display.DisplayObject;
import openfl.display.PixelSnapping;
import openfl.display.Sprite;
import openfl.geom.Matrix;

/**
	Objects that are skewed or mirrored, and are then turned or scaled by their properties.
**/
class SkewedObjects extends Cells
{
	public function new()
	{
		super(3, 2);

		var object:DisplayObject = new Arrow();
		object.transform.matrix = new Matrix(1, 0, 0.6, 1);
		add(object);

		object = new Arrow();
		object.transform.matrix = new Matrix(1, 0.4, 0, 1);
		object.rotation = 60;
		add(object);

		object = new Arrow();
		object.transform.matrix = new Matrix(1, 0, 0.6, 1);
		object.scaleX = 1.5;
		object.scaleY = -0.8;
		add(object);

		object = new Arrow();
		object.transform.matrix = new Matrix(-1, 0.3, 0.2, 1);
		object.rotation = -20;
		add(object);

		// A bitmap in a skewed parent, itself turned, smoothed
		var parent = new Sprite();
		parent.transform.matrix = new Matrix(1, 0, -0.5, 1);
		parent.addChild(createBitmap(true));
		parent.getChildAt(0).rotation = 25;
		add(parent);

		// and not smoothed, mirrored
		parent = new Sprite();
		parent.transform.matrix = new Matrix(-1, 0.4, 0, 1);
		parent.addChild(createBitmap(false));
		parent.getChildAt(0).scaleX = 1.5;
		add(parent);
	}

	private static function createBitmap(smoothing:Bool):Sprite
	{
		var bitmap = new Bitmap(Photo.create(20, 15), PixelSnapping.NEVER, smoothing);
		bitmap.scaleX = bitmap.scaleY = 2;
		bitmap.x = -20;
		bitmap.y = -15;
		var sprite = new Sprite();
		sprite.addChild(bitmap);
		return sprite;
	}
}
