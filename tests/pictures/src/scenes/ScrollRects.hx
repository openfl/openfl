package scenes;

import openfl.display.Bitmap;
import openfl.display.Sprite;
import openfl.geom.Rectangle;

/**
	A scrollRect on objects that are turned, scaled, cached, or in another one with a scrollRect.
**/
class ScrollRects extends Cells
{
	public function new()
	{
		super(3, 2);

		add(createScrolled());

		var turned = createScrolled();
		turned.rotation = 30;
		add(turned);

		var scaled = createScrolled();
		scaled.scaleX = 1.5;
		scaled.scaleY = 0.75;
		add(scaled);

		var outer = new Sprite();
		outer.addChild(createScrolled());
		outer.scrollRect = new Rectangle(6, 10, 20, 24);
		add(outer);

		var cached = createScrolled();
		cached.cacheAsBitmap = true;
		add(cached);

		// Scrolled after it was drawn
		var scrolled = createScrolled();
		add(scrolled);
		scrolled.scrollRect = new Rectangle(20, 0, 20, 50);
	}

	private static function createScrolled():Sprite
	{
		var sprite = new Sprite();
		sprite.addChild(new Bitmap(Photo.create(60, 60)));
		sprite.graphics.beginFill(0x000000);
		sprite.graphics.drawRect(-10, -10, 10, 80);
		sprite.scrollRect = new Rectangle(-4, 20, 30, 30);
		return sprite;
	}
}
