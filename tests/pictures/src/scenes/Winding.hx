package scenes;

import openfl.display.GraphicsPathWinding;
import openfl.Vector;

/**
	Paths that cross themselves, filled by the even-odd rule and by the direction of the outline.
**/
class Winding extends Cells
{
	public function new()
	{
		super(3, 2);

		for (winding in [GraphicsPathWinding.EVEN_ODD, GraphicsPathWinding.NON_ZERO])
		{
			// A star
			addPath([for (i in 0...6) [30 * Math.sin(i * 0.8 * Math.PI), -30 * Math.cos(i * 0.8 * Math.PI)]], winding);
			// A square in a square, in the same direction and in the other one
			addPath([[-28, -28], [28, -28], [28, 28], [-28, 28], [-28, -28], [-12, -12], [12, -12], [12, 12], [-12, 12], [-12, -12]], winding);
			addPath([[-28, -28], [28, -28], [28, 28], [-28, 28], [-28, -28], [-12, -12], [-12, 12], [12, 12], [12, -12], [-12, -12]], winding);
		}
	}

	private function addPath(points:Array<Array<Float>>, winding:GraphicsPathWinding):Void
	{
		var commands = new Vector<Int>();
		var data = new Vector<Float>();
		for (i in 0...points.length)
		{
			// The sixth point begins the inner square
			commands.push(i == 0 || (i == 5 && points.length > 6) ? 1 : 2);
			data.push(points[i][0]);
			data.push(points[i][1]);
		}
		addShape(function(graphics)
		{
			graphics.beginFill(0x305080);
			graphics.drawPath(commands, data, winding);
		});
	}
}
