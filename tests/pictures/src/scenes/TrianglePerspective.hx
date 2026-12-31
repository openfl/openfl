package scenes;

import openfl.Vector;

/**
	Triangles with a picture in perspective: the third number of each corner says how near it is.
**/
class TrianglePerspective extends Cells
{
	public function new()
	{
		super(2, 1);

		// The right side is twice as far away
		addTriangles([-40, -60, 40, -30, -40, 60, 40, 30], [0, 0, 1, 1, 0, 0.5, 0, 1, 1, 1, 1, 0.5]);
		// The upper side is three times as far away
		addTriangles([-12, -60, 12, -60, -40, 60, 40, 60], [0, 0, 1 / 3, 1, 0, 1 / 3, 0, 1, 1, 1, 1, 1]);
	}

	private function addTriangles(vertices:Array<Float>, uvtData:Array<Float>):Void
	{
		addShape(function(graphics)
		{
			graphics.beginBitmapFill(Photo.create(32, 32), null, false, true);
			graphics.drawTriangles(Vector.ofArray(vertices), Vector.ofArray([0, 1, 2, 1, 3, 2]), Vector.ofArray(uvtData));
		});
	}
}
