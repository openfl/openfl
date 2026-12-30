package scenes;

import openfl.display.DisplayObject;
import openfl.display.Graphics;
import openfl.display.Shape;
import openfl.display.Sprite;

/**
	A scene of cells, which are filled from the left to the right and then from the top to the bottom.
**/
class Cells extends Sprite
{
	private var cellCount:Int = 0;
	private var cellHeight:Int;
	private var cellWidth:Int;
	private var columns:Int;

	public function new(columns:Int, rows:Int)
	{
		super();

		this.columns = columns;
		cellWidth = Std.int((Scenes.WIDTH - 2) / columns);
		cellHeight = Std.int((Scenes.HEIGHT - 2) / rows);
	}

	/**
		Puts an object into the next cell, with its 0, 0 in the middle.
	**/
	private function add(object:DisplayObject):Void
	{
		object.x = 1 + (cellCount % columns) * cellWidth + (cellWidth >> 1);
		object.y = 1 + Std.int(cellCount / columns) * cellHeight + (cellHeight >> 1);
		cellCount++;
		addChild(object);
	}

	private function addShape(draw:Graphics->Void):Shape
	{
		var shape = new Shape();
		draw(shape.graphics);
		add(shape);
		return shape;
	}
}
