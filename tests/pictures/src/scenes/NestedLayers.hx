package scenes;

import openfl.display.Bitmap;
import openfl.display.BlendMode;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.ColorTransform;

/**
	Blend modes, masks and color transforms of children, in parents that have a filter, a mask or are cached.
**/
class NestedLayers extends Cells
{
	public function new()
	{
		super(3, 2);

		// Blend modes see only what is in the parent, if that has a filter
		var parent = createParent();
		parent.getChildAt(1).blendMode = BlendMode.MULTIPLY;
		parent.getChildAt(2).blendMode = BlendMode.ADD;
		parent.filters = [new DropShadowFilter(4, 45, 0x000000, 0.8, 4, 4, 1, 3)];
		add(parent);

		// A mask in a mask, with a filter around both
		parent = createParent();
		maskWith(parent.getChildAt(0), parent, -30, -14, 34, 26);
		var outer = new Sprite();
		outer.addChild(parent);
		maskWith(parent, outer, -16, -30, 60, 36);
		outer.filters = [new GlowFilter(0x2040FF, 1, 6, 6, 3, 3)];
		add(outer);

		parent = createParent();
		parent.getChildAt(1).filters = [new BlurFilter(6, 6, 2)];
		maskWith(parent.getChildAt(1), parent, -10, -10, 20, 40);
		parent.getChildAt(0).blendMode = BlendMode.DARKEN;
		parent.filters = [new GlowFilter(0xE00000, 1, 4, 4, 4, 3)];
		add(parent);

		parent = createParent();
		parent.cacheAsBitmap = true;
		parent.transform.colorTransform = new ColorTransform(1, 0.5, 0.5, 1, 0, 0, 120, 0);
		add(parent);

		parent = createParent();
		parent.getChildAt(1).blendMode = BlendMode.DIFFERENCE;
		parent.getChildAt(2).transform.colorTransform = new ColorTransform(0, 1, 1, 0.6, 200, 0, 0, 0);
		parent.cacheAsBitmap = true;
		add(parent);

		parent = createParent();
		parent.getChildAt(1).blendMode = BlendMode.SCREEN;
		parent.blendMode = BlendMode.MULTIPLY;
		parent.rotation = 20;
		maskWith(parent, this, 136, 80, 50, 60);
		add(parent);
	}

	private static function createParent():Sprite
	{
		var sprite = new Sprite();
		var bitmap = new Bitmap(Photo.create(30, 30));
		bitmap.x = -24;
		bitmap.y = -26;
		sprite.addChild(bitmap);
		for (i in 0...2)
		{
			var shape = new Shape();
			shape.graphics.beginFill(i == 0 ? 0xF0A040 : 0x406080);
			shape.graphics.drawRect(i == 0 ? -10 : -18, i == 0 ? -12 : 0, 30, 24);
			sprite.addChild(shape);
		}
		return sprite;
	}

	private static function maskWith(object:DisplayObject, parent:Sprite, x:Int, y:Int, width:Int, height:Int):Void
	{
		var shape = new Shape();
		shape.graphics.beginFill(0x000000);
		shape.graphics.drawRect(x, y, width, height);
		parent.addChild(shape);
		object.mask = shape;
	}
}
