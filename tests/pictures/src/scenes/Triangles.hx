package scenes;

import openfl.display.TriangleCulling;
import openfl.Vector;

/**
	Triangles with a color: by their corners, by a list of them, and culled by their direction.
**/
class Triangles extends Cells
{
	public function new()
	{
		super(3, 1);

		addShape(function(graphics)
		{
			graphics.beginFill(0x40A060);
			graphics.drawTriangles(Vector.ofArray(([-26, -60, 26, -60, -26, -5, 26, 5, -26, 60, 26, 60] : Array<Float>)));
		});

		var vertices = Vector.ofArray(([-26, -60, 26, -60, -26, 60, 26, 60] : Array<Float>));
		for (culling in [TriangleCulling.POSITIVE, TriangleCulling.NEGATIVE])
		{
			addShape(function(graphics)
			{
				graphics.beginFill(0xC06080);
				graphics.drawTriangles(vertices, Vector.ofArray([0, 1, 2, 1, 2, 3]), null, culling);
			});
		}
	}
}
