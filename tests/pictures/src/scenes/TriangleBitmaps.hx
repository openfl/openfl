package scenes;

import openfl.Vector;

/**
	Triangles with parts of a picture: as it is, mirrored, and bent.
**/
class TriangleBitmaps extends Cells
{
	public function new()
	{
		super(3, 2);

		var square:Array<Float> = [-26, -30, 26, -30, -26, 30, 26, 30];
		var bent:Array<Float> = [-26, -30, 10, -20, -14, 30, 26, 20];

		addTriangles(square, [0, 0, 1, 0, 0, 1, 1, 1], true);
		addTriangles(square, [0, 0, 1, 0, 0, 1, 1, 1], false);
		addTriangles(square, [1, 0.25, 0.25, 0.25, 1, 0.75, 0.25, 0.75], true);
		addTriangles(bent, [0, 0, 1, 0, 0, 1, 1, 1], true);
		addTriangles(bent, [0, 0, 1, 0, 0, 1, 1, 1], false);
		addTriangles(bent, [1, 0, 0, 0, 1, 1, 0, 1], true);
	}

	private function addTriangles(vertices:Array<Float>, uvtData:Array<Float>, smooth:Bool):Void
	{
		addShape(function(graphics)
		{
			graphics.beginBitmapFill(Photo.create(32, 32), null, false, smooth);
			graphics.drawTriangles(Vector.ofArray(vertices), Vector.ofArray([0, 1, 2, 1, 3, 2]), Vector.ofArray(uvtData));
		});
	}
}
