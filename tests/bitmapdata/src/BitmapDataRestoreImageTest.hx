package;

import utest.Assert;
import utest.Test;
#if !flash
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display3D.Context3D;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.Vector;
#end

class BitmapDataRestoreImageTest extends Test
{
	#if flash
	public function test_flash()
	{
		Assert.pass();
	}
	#else
	private var context:Context3D;

	// Two rows and three columns, all of them different, with colors that multiplying by the alpha does not change
	private static var PIXELS:Array<Int> = [0xFFFF0000, 0xFF00FF00, 0xFF0000FF, 0x80FFFFFF, 0x00000000, 0xFF123456];

	public function setup():Void
	{
		context = Lib.current.stage != null ? Lib.current.stage.context3D : null;
	}

	private function skip():Bool
	{
		if (context != null) return false;
		Assert.pass();
		return true;
	}

	private function create(transparent:Bool = true):BitmapData
	{
		var bitmapData = new BitmapData(3, 2, transparent, 0);
		for (i in 0...6)
		{
			bitmapData.setPixel32(i % 3, Std.int(i / 3), PIXELS[i]);
		}
		return bitmapData;
	}

	// Only the texture has the pixels then
	private function moveToTexture(bitmapData:BitmapData):Void
	{
		bitmapData.disposeImage();
		bitmapData.getTexture(context);
		Assert.isNull(bitmapData.image);
		Assert.equals(0, bitmapData.getPixel32(0, 0));
	}

	private function pixels(bitmapData:BitmapData):String
	{
		return [
			for (y in 0...bitmapData.height)
				[for (x in 0...bitmapData.width) StringTools.hex(bitmapData.getPixel32(x, y), 8)].join(" ")
		].join(", ");
	}

	public function test_imageThatIsStillThere()
	{
		// Without a texture, disposeImage() has not freed the image yet
		var bitmapData = create();
		bitmapData.disposeImage();
		Assert.isFalse(bitmapData.readable);
		bitmapData.restoreImage();
		Assert.isTrue(bitmapData.readable);
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));

		// Nothing to do
		bitmapData.restoreImage();
		Assert.isTrue(bitmapData.readable);
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));
	}

	public function test_afterDispose()
	{
		var bitmapData = create();
		bitmapData.dispose();
		bitmapData.restoreImage();
		Assert.isFalse(bitmapData.readable);
		Assert.isNull(bitmapData.image);
	}

	public function test_pixels()
	{
		if (skip()) return;

		// One may be left from before, which is not what this looks for
		@:privateAccess context.gl.getError();

		var bitmapData = create();
		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		Assert.isTrue(bitmapData.readable);
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));
		Assert.equals(0, @:privateAccess context.gl.getError());

		// and once more
		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));
	}

	public function test_opaque()
	{
		if (skip()) return;

		var bitmapData = create(false);
		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		Assert.isFalse(bitmapData.image.transparent);
		bitmapData.setPixel32(0, 0, 0x00102030);
		Assert.equals("FF102030 FF00FF00 FF0000FF", pixels(bitmapData).split(", ")[0]);
	}

	public function test_drawnOnTheGPU()
	{
		if (skip()) return;

		var bitmapData = create();
		moveToTexture(bitmapData);
		var shape = new Shape();
		shape.graphics.beginFill(0xFF8000);
		shape.graphics.drawRect(1, 1, 1, 1);
		bitmapData.draw(shape);
		bitmapData.restoreImage();
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF FFFF8000 FF123456", pixels(bitmapData));
	}

	public function test_drawnOnTheGPUWithoutTheColorTransformOfTheSource()
	{
		if (skip()) return;

		// AIR 32 gives these pixels
		var parent = new Sprite();
		parent.transform.colorTransform = new ColorTransform(0, 1, 1, 0.5);
		var source = new Sprite();
		source.x = 7;
		source.transform.colorTransform = new ColorTransform(0, 0, 0, 0, 255);
		parent.addChild(source);
		var changed = new Shape();
		changed.graphics.beginFill(0x4080C0);
		changed.graphics.drawRect(0, 0, 1, 1);
		changed.transform.colorTransform = new ColorTransform(0.5, 1, 1, 1);
		source.addChild(changed);
		var plain = new Shape();
		plain.graphics.beginFill(0x4080C0);
		plain.graphics.drawRect(1, 0, 1, 1);
		source.addChild(plain);

		var bitmapData = create();
		moveToTexture(bitmapData);
		bitmapData.draw(source);
		bitmapData.draw(source, new Matrix(1, 0, 0, 1, 0, 1), new ColorTransform(1, 0, 1));
		bitmapData.restoreImage();
		Assert.equals("FF2080C0 FF4080C0 FF0000FF, FF2000C0 FF4000C0 FF123456", pixels(bitmapData));
	}

	@:access(openfl.display.Graphics)
	public function test_trianglesDrawnInBothWays()
	{
		if (skip()) return;

		// black on the left, white on the right, and nearer on the left: AIR 32 shows the edge at 81
		var fill = new BitmapData(64, 64, false, 0xFFFFFF);
		fill.fillRect(new Rectangle(0, 0, 32, 64), 0x000000);
		var shape = new Shape();
		shape.graphics.beginBitmapFill(fill, null, false, false);
		shape.graphics.drawTriangles(Vector.ofArray([0.0, 0, 100, 0, 0, 100, 100, 100]), Vector.ofArray([0, 1, 2, 1, 3, 2]),
			Vector.ofArray([0.0, 0, 1, 1, 0, 0.25, 0, 1, 1, 1, 1, 0.25]));

		function draw(inHardware:Bool):BitmapData
		{
			var bitmapData = new BitmapData(100, 100, true, 0);
			if (inHardware) moveToTexture(bitmapData);
			bitmapData.draw(shape);
			if (inHardware) bitmapData.restoreImage();
			return bitmapData;
		}

		function isBlack(bitmapData:BitmapData, x:Int):Bool
		{
			return bitmapData.getPixel32(x, 20) == 0xFF000000;
		}

		var first = draw(true);
		Assert.isTrue(isBlack(first, 78));
		Assert.isFalse(isBlack(first, 84));

		// also after it was drawn in software, where it has no perspective
		var software = draw(false);
		Assert.isTrue(isBlack(software, 40));
		Assert.isFalse(isBlack(software, 90));
		var image = shape.graphics.__bitmap;
		for (i in 0...2)
		{
			Assert.equals(0, first.compare(draw(true)));
			Assert.equals(0, software.compare(draw(false)));
			// which is not done again
			Assert.equals(image, shape.graphics.__bitmap);
		}

		// and both draw what it has become
		shape.graphics.clear();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 100, 100);
		Assert.equals(0xFFFF0000, draw(true).getPixel32(40, 20));
		Assert.isNull(shape.graphics.__bitmap);
		Assert.equals(0xFFFF0000, draw(false).getPixel32(40, 20));
		Assert.equals(0xFFFF0000, draw(true).getPixel32(40, 20));

		// a circle is always drawn in software
		shape.graphics.drawCircle(50, 50, 40);
		Assert.equals(0, draw(false).compare(draw(true)));
	}

	public function test_changesAfterwards()
	{
		if (skip()) return;

		var bitmapData = create();
		moveToTexture(bitmapData);
		bitmapData.restoreImage();

		// The texture gets them
		bitmapData.setPixel32(0, 0, 0xFFABCDEF);
		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		Assert.equals("FFABCDEF FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));

		// and those of fillRect(), which fills a texture that has been rendered to without the image
		bitmapData.fillRect(new Rectangle(1, 0, 2, 1), 0xFF808080);
		Assert.equals("FFABCDEF FF808080 FF808080, 80FFFFFF 00000000 FF123456", pixels(bitmapData));
		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		Assert.equals("FFABCDEF FF808080 FF808080, 80FFFFFF 00000000 FF123456", pixels(bitmapData));

		// also after another change that the texture does not have yet
		bitmapData.setPixel32(2, 1, 0xFFFFFFFF);
		bitmapData.fillRect(new Rectangle(0, 0, 1, 2), 0xFF000000);
		Assert.equals("FF000000 FF808080 FF808080, FF000000 00000000 FFFFFFFF", pixels(bitmapData));
		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		Assert.equals("FF000000 FF808080 FF808080, FF000000 00000000 FFFFFFFF", pixels(bitmapData));
	}

	public function test_fromTexture()
	{
		if (skip()) return;

		var texture = context.createRectangleTexture(3, 2, BGRA, true);
		texture.uploadFromBitmapData(create());
		var bitmapData = BitmapData.fromTexture(texture);
		Assert.isFalse(bitmapData.readable);
		bitmapData.restoreImage();
		Assert.isTrue(bitmapData.readable);
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));
		texture.dispose();
	}

	@:access(openfl.display3D.Context3D)
	@:access(openfl.display3D.textures.TextureBase)
	public function test_textureThatCannotBeRead()
	{
		if (skip()) return;

		// OpenGL does not read an empty texture, as it does not read a compressed one
		var texture = context.createTexture(4, 4, BGRA, false);
		var gl = context.gl;
		context.__bindGLTexture2D(texture.__textureID);
		gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 0, 0, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
		context.__bindGLTexture2D(null);
		var bitmapData = BitmapData.fromTexture(texture);
		bitmapData.restoreImage();
		Assert.isFalse(bitmapData.readable);
		Assert.isNull(bitmapData.image);
		texture.dispose();
	}

	public function test_renderTarget()
	{
		if (skip()) return;

		// Rendering goes on where it was
		var target = context.createRectangleTexture(4, 4, BGRA, true);
		context.setRenderToTexture(target);
		context.clear(1, 0, 0, 1);
		var bitmapData = create();
		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		context.clear(0, 1, 0, 1);
		context.setRenderToBackBuffer();
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));

		moveToTexture(bitmapData);
		bitmapData.restoreImage();
		Assert.equals("FFFF0000 FF00FF00 FF0000FF, 80FFFFFF 00000000 FF123456", pixels(bitmapData));

		var drawn = BitmapData.fromTexture(target);
		drawn.restoreImage();
		Assert.equals(0xFF00FF00, drawn.getPixel32(3, 3));
		target.dispose();
	}
	#end
}
