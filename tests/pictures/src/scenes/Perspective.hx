package scenes;

import openfl.display.Bitmap;
import openfl.display.Sprite;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;

/**
	Objects in space: turned around each axis, farther away and nearer, and one in another.
**/
class Perspective extends Cells
{
	public function new()
	{
		super(3, 2);

		var projection = new PerspectiveProjection();
		projection.focalLength = 250;
		projection.projectionCenter = new Point(Scenes.WIDTH / 2, Scenes.HEIGHT / 2);
		transform.perspectiveProjection = projection;

		var object = createObject();
		object.rotationX = 50;
		add(object);

		object = createObject();
		object.rotationY = 50;
		add(object);

		object = createObject();
		object.rotationZ = 30;
		object.rotationX = -40;
		add(object);

		object = createObject();
		object.z = 120;
		add(object);

		object = createObject();
		object.z = -50;
		object.scaleX = 0.5;
		add(object);

		var parent = new Sprite();
		parent.rotationY = -40;
		var child = createObject();
		child.rotationX = 40;
		parent.addChild(child);
		add(parent);
	}

	private static function createObject():Sprite
	{
		var sprite = new Sprite();
		var bitmap = new Bitmap(Photo.create(48, 56));
		bitmap.smoothing = true;
		bitmap.x = -24;
		bitmap.y = -28;
		sprite.addChild(bitmap);
		return sprite;
	}
}
