package;

#if (js && html5)
import js.Browser;
import js.html.Element;
import lime.graphics.RenderContext;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DOMRenderer;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.Window;
import openfl.filters.DropShadowFilter;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Rectangle;
#end
import haxe.PosInfos;
import utest.Assert;
import utest.Test;

/**
	Where the browser shows the elements of objects that have a 3D matrix.
**/
#if (js && html5)
@:access(lime.graphics.RenderContext)
@:access(lime.ui.Window)
@:access(openfl.display.DisplayObjectRenderer)
@:access(openfl.display.DOMRenderer)
@:access(openfl.display.Stage)
@:access(openfl.display.Window)
#end
class DOMTransform3DTest extends Test
{
	#if (js && html5)
	private var element:Element;
	private var stage:Stage;

	public function setup():Void
	{
		element = Browser.document.createDivElement();
		element.style.position = "absolute";
		element.style.left = "0px";
		element.style.top = "0px";
		element.style.width = "400px";
		element.style.height = "300px";
		Browser.document.body.appendChild(element);

		var window:Window = Type.createEmptyInstance(Window);
		window.__scale = 1;
		window.__width = 400;
		window.__height = 300;
		window.onRender = new lime.app.Event<RenderContext->Void>();
		stage = new Stage(window, 0xFFFFFF);
		window.stage = stage;
		stage.__renderer = new DOMRenderer(element);
		stage.__renderer.__stage = stage;
		stage.__renderer.__worldTransform = stage.__displayMatrix;
	}

	public function teardown():Void
	{
		Browser.document.body.removeChild(element);
	}

	// The box of the one element that is seen, in pixels, or null when none is
	private function getBox():Rectangle
	{
		stage.__onLimeRender(new RenderContext());

		var origin = element.getBoundingClientRect();
		var result = null;
		for (child in element.children)
		{
			var box = child.getBoundingClientRect();
			if (box.width * box.height == 0) continue;
			Assert.isNull(result);
			result = new Rectangle(box.left - origin.left, box.top - origin.top, box.width, box.height);
		}
		return result;
	}

	// The canvas of a shape is up to a pixel larger than what is drawn in it
	private function checkBox(x:Float, y:Float, width:Float, height:Float, ?pos:PosInfos):Void
	{
		var box = getBox();
		if (!Assert.notNull(box, "nothing is seen", pos)) return;

		Assert.floatEquals(x, box.x, 0.01, null, pos);
		Assert.floatEquals(y, box.y, 0.01, null, pos);
		Assert.isTrue(box.width > width - 0.01 && box.width < width + 1.01, "width " + box.width, pos);
		Assert.isTrue(box.height > height - 0.01 && box.height < height + 1.01, "height " + box.height, pos);
	}

	private function objects():Array<DisplayObject>
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 40, 40);
		return [shape, new Bitmap(new BitmapData(40, 40, false, 0xFF0000))];
	}

	private function place(object:DisplayObject, scaleX:Float, scaleY:Float, scaleZ:Float):Void
	{
		var matrix = new Matrix3D();
		matrix.appendScale(scaleX, scaleY, scaleZ);
		matrix.appendTranslation(10, 20, 0);
		object.transform.matrix3D = matrix;
	}

	public function test_matrixWithoutInverse():Void
	{
		for (object in objects())
		{
			stage.addChild(object);
			place(object, 1, 1, 1);
			checkBox(10, 20, 40, 40);

			for (scales in [[0.0, 1, 1], [1.0, 0, 1], [0.0, 0, 0]])
			{
				// Flash refuses these. The object is not seen, and is again once it has a size
				place(object, scales[0], scales[1], scales[2]);
				Assert.isNull(getBox());
				place(object, 0.5, 1, 1);
				checkBox(10, 20, 20, 40);
			}

			// One with no depth is as large as without the matrix
			place(object, 1, 1, 0);
			checkBox(10, 20, 40, 40);
			stage.removeChild(object);
		}
	}

	public function test_filtersOfButton():Void
	{
		// With filters the button is one element, a bitmap of the state that is shown, and without them the state's
		var up = objects()[0];
		var button = new SimpleButton(up, up, up, up);
		button.x = 10;
		button.y = 20;
		stage.addChild(button);
		checkBox(10, 20, 40, 40);

		for (i in 0...2)
		{
			button.filters = [new DropShadowFilter(10, 90, 0, 1, 0, 0)];
			checkBox(10, 20, 40, 50);
			button.upState = objects()[1];
			checkBox(10, 20, 40, 50);
			button.filters = null;
			checkBox(10, 20, 40, 40);
			button.upState = up;
			checkBox(10, 20, 40, 40);
		}

		stage.removeChild(button);
	}

	public function test_filtersOfParent():Void
	{
		// Only the parent has an element, and none once there is nothing in it
		var up = objects()[0];
		for (object in objects().concat([new SimpleButton(up, up, up, up)]))
		{
			var parent = new Sprite();
			stage.addChild(parent);
			parent.addChild(object);
			checkBox(0, 0, 40, 40);
			parent.filters = [new DropShadowFilter(10, 90, 0, 1, 0, 0)];
			checkBox(0, 0, 40, 50);
			parent.removeChild(object);
			Assert.isNull(getBox());
			parent.addChild(object);
			checkBox(0, 0, 40, 50);
			stage.removeChild(parent);
			Assert.isNull(getBox());
		}
	}

	public function test_noPerspective():Void
	{
		for (object in objects())
		{
			stage.addChild(object);

			for (fieldOfView in [0, 180, -10, Math.NaN])
			{
				// Flash refuses these too. The object is as large at any distance
				var projection = new PerspectiveProjection();
				projection.fieldOfView = fieldOfView;
				stage.transform.perspectiveProjection = projection;
				place(object, 1, 1, 1);
				object.z = 500;
				checkBox(10, 20, 40, 40);
			}

			// With an angle, it is smaller the farther it is away, and drawn toward the center, (250, 250)
			var projection = new PerspectiveProjection();
			projection.fieldOfView = 90;
			stage.transform.perspectiveProjection = projection;
			place(object, 1, 1, 1);
			object.z = 250;
			checkBox(130, 135, 20, 20);
			stage.removeChild(object);
		}
	}
	#else
	public function test_test():Void
	{
		Assert.pass();
	}
	#end
}
