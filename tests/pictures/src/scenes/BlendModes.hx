package scenes;

import openfl.display.Bitmap;
import openfl.display.BlendMode;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.Sprite;

/**
	Each blend mode with a shape, half of it transparent, and with a picture, over a picture.
**/
class BlendModes extends Sprite
{
	public function new()
	{
		super();

		var modes:Array<BlendMode> = [
			BlendMode.NORMAL, BlendMode.LAYER, BlendMode.MULTIPLY, BlendMode.SCREEN, BlendMode.LIGHTEN, BlendMode.DARKEN, BlendMode.DIFFERENCE,
			BlendMode.ADD, BlendMode.SUBTRACT, BlendMode.INVERT, BlendMode.OVERLAY, BlendMode.HARDLIGHT, BlendMode.ALPHA, BlendMode.ERASE
		];
		var photo = Photo.create(38, 48);
		var small = Photo.create(24, 16);

		for (i in 0...modes.length)
		{
			var cell = new Sprite();
			cell.x = 1 + (i % 5) * 40;
			cell.y = 1 + Std.int(i / 5) * 50;
			// These two take away from the layer that they are in
			if (modes[i] == BlendMode.ALPHA || modes[i] == BlendMode.ERASE) cell.blendMode = BlendMode.LAYER;
			cell.addChild(new Bitmap(photo));

			var shape = new Shape();
			shape.graphics.beginFill(0xF0A020);
			shape.graphics.drawRect(4, 4, 15, 18);
			shape.graphics.beginFill(0x2060E0, 0.5);
			shape.graphics.drawRect(19, 4, 15, 18);
			addBlended(cell, shape, modes[i]);

			var bitmap = new Bitmap(small);
			bitmap.x = 7;
			bitmap.y = 27;
			bitmap.alpha = 0.75;
			addBlended(cell, bitmap, modes[i]);
			addChild(cell);
		}
	}

	private function addBlended(cell:Sprite, object:DisplayObject, mode:BlendMode):Void
	{
		object.blendMode = mode;
		cell.addChild(object);
	}
}
