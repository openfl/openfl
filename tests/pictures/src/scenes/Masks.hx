package scenes;

import openfl.display.Bitmap;
import openfl.display.GradientType;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;

/**
	Masks of shapes, masks in masks, masks that are turned or that a parent moves, scrollRect, and masks with an alpha.
**/
class Masks extends Sprite
{
	public function new()
	{
		super();

		// A shape of two parts as the mask
		var cell = addCell(0, 0);
		var mask = new Shape();
		mask.graphics.beginFill(0x000000);
		mask.graphics.drawCircle(24, 26, 20);
		mask.graphics.drawRect(34, 48, 24, 18);
		cell.addChild(mask);
		cell.getChildAt(0).mask = mask;

		// A turned mask in a masked parent
		cell = addCell(1, 0);
		mask = createRect(0, 0, 40, 40);
		mask.x = 30;
		mask.y = 5;
		mask.rotation = 45;
		cell.addChild(mask);
		cell.getChildAt(0).mask = mask;
		var outer = createRect(8, 12, 60, 40);
		cell.addChild(outer);
		cell.mask = outer;

		// A mask that is elsewhere, in a parent that is moved and scaled
		cell = addCell(2, 0);
		var parent = new Sprite();
		parent.x = 140;
		parent.y = 10;
		parent.scaleX = 2;
		mask = createRect(0, 0, 20, 45);
		parent.addChild(mask);
		addChild(parent);
		cell.mask = mask;

		// A scrollRect, with a mask in it that reaches out of it
		cell = addCell(0, 1);
		cell.scrollRect = new Rectangle(10, 8, 44, 50);
		mask = new Shape();
		mask.graphics.beginFill(0x000000);
		mask.graphics.drawEllipse(0, 14, 64, 56);
		cell.addChild(mask);
		cell.getChildAt(0).mask = mask;

		// The alpha of a cached mask counts if what it masks is cached too
		cell = addCell(1, 1);
		mask = createGradient();
		cell.addChild(mask);
		mask.cacheAsBitmap = true;
		cell.getChildAt(0).cacheAsBitmap = true;
		cell.getChildAt(0).mask = mask;

		// and does not otherwise
		cell = addCell(2, 1);
		mask = createGradient();
		cell.addChild(mask);
		cell.getChildAt(0).mask = mask;
	}

	private function addCell(column:Int, row:Int):Sprite
	{
		var cell = new Sprite();
		cell.x = 2 + column * 66;
		cell.y = 3 + row * 74;
		cell.addChild(new Bitmap(Photo.create(62, 70)));
		addChild(cell);
		return cell;
	}

	private static function createRect(x:Float, y:Float, width:Float, height:Float):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0x000000);
		shape.graphics.drawRect(x, y, width, height);
		return shape;
	}

	private static function createGradient():Shape
	{
		var matrix = new Matrix();
		matrix.createGradientBox(50, 60);
		var shape = new Shape();
		shape.graphics.beginGradientFill(GradientType.LINEAR, [0x000000, 0x000000], [1, 0.1], [0, 255], matrix);
		shape.graphics.drawRect(6, 5, 50, 60);
		return shape;
	}
}
