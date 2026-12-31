package scenes;

import openfl.display.BlendMode;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.ColorTransform;

/**
	Filters of parents and children together, and with masks, alpha, blend modes and color transforms.
**/
class FiltersNested extends Cells
{
	public function new()
	{
		super(3, 2);

		var parent = createParent();
		parent.filters = [new DropShadowFilter(5, 45, 0x000000, 0.8, 4, 4, 1, 3)];
		parent.getChildAt(0).filters = [new GlowFilter(0x2040FF, 1, 6, 6, 2, 3)];
		add(parent);

		parent = createParent();
		parent.alpha = 0.5;
		parent.filters = [new GlowFilter(0xE00000, 1, 6, 6, 3, 3)];
		add(parent);

		// The mask cuts what the filter has made
		parent = createParent();
		parent.filters = [new GlowFilter(0x008000, 1, 8, 8, 3, 3)];
		var mask = new Shape();
		mask.graphics.beginFill(0x000000);
		mask.graphics.drawRect(-30, -10, 60, 30);
		parent.addChild(mask);
		parent.mask = mask;
		add(parent);

		parent = createParent();
		parent.getChildAt(1).blendMode = BlendMode.MULTIPLY;
		parent.getChildAt(1).filters = [new BlurFilter(4, 4, 3)];
		add(parent);

		parent = createParent();
		parent.transform.colorTransform = new ColorTransform(0.3, 1, 1, 1, 0, 0, 100, 0);
		parent.filters = [new DropShadowFilter(5, 45, 0xFF0000, 1, 4, 4, 1, 3)];
		add(parent);

		// A mask with a filter
		parent = createParent();
		mask = new Shape();
		mask.graphics.beginFill(0x000000);
		mask.graphics.drawCircle(0, 0, 16);
		mask.filters = [new BlurFilter(8, 8, 3)];
		mask.cacheAsBitmap = true;
		parent.cacheAsBitmap = true;
		parent.addChild(mask);
		parent.mask = mask;
		add(parent);
	}

	private static function createParent():Sprite
	{
		var sprite = new Sprite();
		for (i in 0...2)
		{
			var shape = new Shape();
			shape.graphics.beginFill(i == 0 ? 0xF0C040 : 0x40A0A0);
			shape.graphics.drawRect(-20 + i * 14, -22 + i * 18, 26, 26);
			sprite.addChild(shape);
		}
		return sprite;
	}
}
