package scenes;

import openfl.display.Shape;
import openfl.display.Sprite;

/**
	Cached objects: as they are, turned, scaled with their parent, one in the other, and moved.
**/
class CacheAsBitmap extends Cells
{
	public function new()
	{
		super(3, 2);

		add(createCached());

		var turned = createCached();
		turned.rotation = 30;
		add(turned);

		var parent = new Sprite();
		parent.scaleX = 1.4;
		parent.scaleY = 0.7;
		parent.addChild(createCached());
		add(parent);

		// Changed after it was cached
		var changed = createCached();
		add(changed);
		changed.graphics.beginFill(0x40A060);
		changed.graphics.drawRect(-10, 8, 20, 10);

		// One that is cached in one that is cached
		var outer = createCached();
		var inner = createCached();
		inner.scaleX = inner.scaleY = 0.5;
		inner.x = 12;
		inner.y = 14;
		outer.addChild(inner);
		add(outer);

		// Moved after it was cached, by whole pixels
		var moved = createCached();
		add(moved);
		moved.x += 4;
		moved.y -= 3;
	}

	private static function createCached():Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.lineStyle(2, 0x203050);
		sprite.graphics.beginFill(0x70B0E0);
		sprite.graphics.drawRoundRect(-20, -26, 40, 52, 16, 16);
		var shape = new Shape();
		shape.graphics.beginFill(0xF0A030);
		shape.graphics.drawCircle(-4, -6, 10);
		sprite.addChild(shape);
		sprite.cacheAsBitmap = true;
		return sprite;
	}
}
