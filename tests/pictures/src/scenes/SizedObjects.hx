package scenes;

import openfl.geom.Matrix;

/**
	The width and height of objects that are turned, skewed or mirrored.
**/
class SizedObjects extends Cells
{
	public function new()
	{
		super(3, 2);

		var object = new Arrow();
		object.width = 56;
		object.height = 20;
		add(object);

		object = new Arrow();
		object.rotation = 30;
		object.width = 54;
		add(object);

		object = new Arrow();
		object.rotation = -60;
		object.width = 40;
		object.height = 40;
		add(object);

		object = new Arrow();
		object.transform.matrix = new Matrix(1, 0, 0.6, 1);
		object.width = 40;
		add(object);

		object = new Arrow();
		object.transform.matrix = new Matrix(-1, 0.3, 0.2, 1);
		object.width = 50;
		object.height = 30;
		add(object);

		object = new Arrow();
		object.transform.matrix = new Matrix(1, 0.4, -0.3, 1);
		object.height = 60;
		add(object);
	}
}
