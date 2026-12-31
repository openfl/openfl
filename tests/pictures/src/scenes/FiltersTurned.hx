package scenes;

import openfl.display.Bitmap;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.filters.BevelFilter;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;

/**
	Filters on objects that are turned, scaled or mirrored, themselves or with their parent: neither the angle nor the
	distance of a filter goes along with any of it.
**/
class FiltersTurned extends Cells
{
	public function new()
	{
		super(3, 2);

		var turned = createShape(0xE05030);
		turned.rotation = 30;
		turned.filters = [new DropShadowFilter(6, 45, 0x000000, 0.8, 4, 4, 1, 3)];
		add(turned);

		var scaled = createShape(0x30A050);
		scaled.scaleX = 1.5;
		scaled.scaleY = 0.5;
		scaled.filters = [new GlowFilter(0x2040FF, 1, 8, 8, 2, 3)];
		add(scaled);

		var mirrored = createShape(0x3070D0);
		mirrored.scaleX = -1;
		mirrored.filters = [new DropShadowFilter(6, 45, 0xA00000, 1, 4, 4, 1, 3)];
		add(mirrored);

		var parent = new Sprite();
		parent.rotation = 90;
		var child = createShape(0xD0B020);
		child.filters = [new BevelFilter(3, 45, 0xFFFFFF, 1, 0x000000, 1, 4, 4, 1, 3)];
		parent.addChild(child);
		add(parent);

		var photo = new Sprite();
		var bitmap = new Bitmap(Photo.create(40, 30));
		bitmap.x = -20;
		bitmap.y = -15;
		photo.addChild(bitmap);
		photo.rotation = -20;
		photo.filters = [new BlurFilter(6, 2, 3)];
		add(photo);

		parent = new Sprite();
		parent.scaleX = parent.scaleY = 1.4;
		child = createShape(0x8040C0);
		child.rotation = 45;
		child.filters = [new DropShadowFilter(5, 0, 0x000000, 1, 0, 0), new GlowFilter(0xFFC000, 1, 4, 4, 3, 3)];
		parent.addChild(child);
		add(parent);
	}

	private static function createShape(color:Int):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(color);
		shape.graphics.drawRect(-16, -12, 32, 24);
		shape.graphics.beginFill(0xFFFFFF);
		shape.graphics.drawRect(-12, -8, 8, 8);
		return shape;
	}
}
