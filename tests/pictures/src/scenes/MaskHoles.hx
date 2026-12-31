package scenes;

import openfl.display.Bitmap;
import openfl.display.Graphics;
import openfl.display.GraphicsPathWinding;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.Vector;

/**
	Shapes with holes, and below each the same shape as a mask. As a mask, a shape is filled wherever its outline goes round
	in one direction, also twice: only an inner outline that goes the other way is a hole.
**/
class MaskHoles extends Sprite
{
	public function new()
	{
		super();

		add(0, function(graphics)
		{
			graphics.drawCircle(30, 34, 26);
			graphics.drawRect(20, 24, 20, 20);
		});

		add(1, function(graphics)
		{
			graphics.drawRect(4, 8, 52, 52);
			graphics.moveTo(20, 24);
			graphics.lineTo(20, 44);
			graphics.lineTo(40, 44);
			graphics.lineTo(40, 24);
			graphics.lineTo(20, 24);
		});

		add(2, function(graphics)
		{
			// A star with five points, which crosses itself
			var data = new Vector<Float>();
			var commands = new Vector<Int>();
			for (i in 0...6)
			{
				commands.push(i == 0 ? 1 : 2);
				data.push(30 + 28 * Math.sin(i * 0.8 * Math.PI));
				data.push(36 - 28 * Math.cos(i * 0.8 * Math.PI));
			}
			graphics.drawPath(commands, data, GraphicsPathWinding.EVEN_ODD);
		});
	}

	private function add(column:Int, draw:Graphics->Void):Void
	{
		var shape = createShape(draw);
		shape.x = 4 + column * 66;
		shape.y = 2;
		addChild(shape);

		var cell = new Sprite();
		cell.x = 4 + column * 66;
		cell.y = 76;
		cell.addChild(new Bitmap(Photo.create(60, 70)));
		var mask = createShape(draw);
		cell.addChild(mask);
		cell.getChildAt(0).mask = mask;
		addChild(cell);
	}

	private static function createShape(draw:Graphics->Void):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0x305080);
		draw(shape.graphics);
		shape.graphics.endFill();
		return shape;
	}
}
