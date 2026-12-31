package scenes;

import openfl.display.Shape;
import openfl.display.Sprite;

/**
	What opaqueBackground fills: the bounds of an object, turned with it, and its children too.
**/
class OpaqueBackgrounds extends Cells
{
	public function new()
	{
		super(3, 2);

		add(createObject());

		var turned = createObject();
		turned.rotation = 30;
		add(turned);

		var parent = createObject();
		var child = new Shape();
		child.graphics.beginFill(0x2060C0);
		child.graphics.drawCircle(14, 14, 10);
		parent.addChild(child);
		add(parent);

		var faded = createObject();
		faded.alpha = 0.5;
		add(faded);

		var cached = createObject();
		cached.cacheAsBitmap = true;
		add(cached);

		var removed = createObject();
		removed.opaqueBackground = null;
		add(removed);
	}

	private static function createObject():Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xD04060);
		sprite.graphics.drawEllipse(-22, -14, 44, 28);
		sprite.opaqueBackground = 0xF0E080;
		return sprite;
	}
}
