package scenes;

import openfl.display.Bitmap;
import openfl.display.Sprite;
import openfl.geom.ColorTransform;

/**
	Color transforms with factors and offsets, of a shape, of a picture and of nested containers.
**/
class ColorTransforms extends Cells
{
	public function new()
	{
		super(4, 2);

		addTransformed(new ColorTransform(0.5, 1, 1.5, 1));
		addTransformed(new ColorTransform(1, 1, 1, 1, 100, 0, -100, 0));
		addTransformed(new ColorTransform(-1, -1, -1, 1, 255, 255, 255, 0));
		addTransformed(new ColorTransform(1, 1, 1, 0.5));
		addTransformed(new ColorTransform(1, 1, 1, 1, 0, 0, 0, -100));
		addTransformed(new ColorTransform(0, 0, 0, 1, 0x40, 0x80, 0xC0, 0));

		// The transform of the child comes first
		var outer = new Sprite();
		var inner = createObject();
		inner.transform.colorTransform = new ColorTransform(1, 0.5, 0.5, 1, 0, 60, 0, 0);
		outer.addChild(inner);
		outer.transform.colorTransform = new ColorTransform(0.5, 1, 1, 0.8, 0, 0, 90, 0);
		add(outer);

		// The alpha is a part of the transform
		var faded = createObject();
		faded.transform.colorTransform = new ColorTransform(1, 1, 1, 1, 0, 80, 0, 0);
		faded.alpha = 0.4;
		add(faded);
	}

	private function addTransformed(colorTransform:ColorTransform):Void
	{
		var object = createObject();
		object.transform.colorTransform = colorTransform;
		add(object);
	}

	private static function createObject():Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xE09040);
		sprite.graphics.drawRect(-20, -32, 24, 28);
		sprite.graphics.beginFill(0x4060C0, 0.5);
		sprite.graphics.drawCircle(8, -18, 12);
		var bitmap = new Bitmap(Photo.create(40, 30));
		bitmap.x = -20;
		bitmap.y = 2;
		sprite.addChild(bitmap);
		return sprite;
	}
}
