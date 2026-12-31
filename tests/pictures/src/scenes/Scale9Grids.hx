package scenes;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.geom.Rectangle;

/**
	Shapes with a scale9Grid, whose corners stay as they are: wider, higher, smaller, and in a scaled parent.
**/
class Scale9Grids extends Cells
{
	public function new()
	{
		super(3, 2);

		add(createFrame(1, 1));
		add(createFrame(1.8, 1));
		add(createFrame(1, 2));
		add(createFrame(1.8, 1.8));
		add(createFrame(0.7, 1.5));

		var parent = new Sprite();
		parent.scaleX = 1.5;
		parent.addChild(createFrame(1, 1.8));
		add(parent);
	}

	private static function createFrame(scaleX:Float, scaleY:Float):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0x305080);
		shape.graphics.drawRoundRect(-16, -16, 32, 32, 16, 16);
		shape.graphics.beginFill(0xF0E0B0);
		shape.graphics.drawRect(-9, -9, 18, 18);
		shape.graphics.beginFill(0xD04040);
		shape.graphics.drawCircle(11, -11, 3);
		shape.scale9Grid = new Rectangle(-8, -8, 16, 16);
		shape.scaleX = scaleX;
		shape.scaleY = scaleY;
		return shape;
	}
}
