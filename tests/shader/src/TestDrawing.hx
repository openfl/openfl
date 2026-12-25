package;

import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.IBitmapDrawable;
import openfl.Lib;
import utest.Assert;
#if !flash
import openfl.display.Shape;
import openfl.display._internal.Context3DShaderRunner;
#end

/**
	Draws with the renderer that runs shaders and reads the pixels back: AIR's own, or OpenFL's OpenGL renderer.
**/
class TestDrawing
{
	public static function isSupported():Bool
	{
		#if flash
		return true;
		#else
		return Lib.current.stage != null && Lib.current.stage.context3D != null;
		#end
	}

	/**
		For the first line of a test: passes the test where nothing can be drawn.
	**/
	public static function skip():Bool
	{
		if (isSupported()) return false;
		Assert.pass();
		return true;
	}

	/**
		What `BitmapData.draw()` draws into a transparent bitmap, or into one filled with a color.
	**/
	public static function draw(source:IBitmapDrawable, width:Int, height:Int, ?background:Int):BitmapData
	{
		#if flash
		var bitmapData = new BitmapData(width, height, background == null, background == null ? 0 : background);
		bitmapData.draw(source);
		return bitmapData;
		#else
		return drawAll([source], width, height, background);
		#end
	}

	/**
		What the stage shows of an object that is put on it at 0, 0, or null where the window has no pixels to read.
	**/
	@:access(openfl.display.Stage)
	@:access(openfl.display3D.Context3D)
	public static function drawOnStage(object:DisplayObject, width:Int, height:Int):BitmapData
	{
		var stage = Lib.current.stage;
		stage.addChild(object);

		#if flash
		var bitmapData = new BitmapData(width, height, true, 0);
		bitmapData.draw(stage);
		#else
		var context = stage.context3D;
		stage.__forceRender = true;
		stage.__render(stage.window.context);
		stage.__forceRender = false;

		// The rows of the window's pixels go from the bottom up, and a point of the stage may be more than one of them
		var gl = context.gl;
		var scale = Std.int(stage.window.scale);
		var rowLength = width * scale;
		var data = new openfl.utils._internal.UInt8Array(rowLength * height * scale * 4);
		context.setRenderToBackBuffer();
		context.__flushGLFramebuffer();
		gl.readPixels(0, (stage.window.height - height) * scale, rowLength, height * scale, gl.RGBA, gl.UNSIGNED_BYTE, data);
		var bitmapData = new BitmapData(width, height, true, 0);

		for (y in 0...height)
		{
			for (x in 0...width)
			{
				var i = ((height - y) * scale - 1) * rowLength * 4 + x * scale * 4;
				bitmapData.setPixel32(x, y, (data[i + 3] << 24) | (data[i] << 16) | (data[i + 1] << 8) | data[i + 2]);
			}
		}
		#end

		stage.removeChild(object);
		return bitmapData;
	}

	#if !flash
	/**
		Draws objects one after the other into the same texture.
	**/
	public static function drawAll(sources:Array<IBitmapDrawable>, width:Int, height:Int, ?background:Int):BitmapData
	{
		var context = Lib.current.stage.context3D;
		var texture = context.createRectangleTexture(width, height, BGRA, true);
		// What a new texture has in it is up to the driver
		context.setRenderToTexture(texture);
		context.clear(0, 0, 0, 0);
		context.setRenderToBackBuffer();
		var bitmapData = BitmapData.fromTexture(texture);

		if (background != null)
		{
			var shape = new Shape();
			shape.graphics.beginFill(background);
			shape.graphics.drawRect(0, 0, width, height);
			bitmapData.draw(shape);
		}

		for (source in sources) bitmapData.draw(source);

		var result = BitmapData.fromImage(Context3DShaderRunner.readImage(context, texture, width, height, true));
		texture.dispose();
		return result;
	}
	#end

	/**
		Compares the pixels from `x`, `y` to the right, given in hexadecimal, or those down from there. What
		is compared is the colors multiplied by their alpha, as they are kept, and each may be a little off,
		as OpenGL may round the other way.
	**/
	public static function equalPixels(expected:String, bitmapData:BitmapData, x:Int, y:Int, down:Bool = false, tolerance:Float = 1.5,
			?pos:haxe.PosInfos):Void
	{
		var pixels = [for (pixel in expected.split(" ")) Std.parseInt("0x" + pixel)];
		var actual = [
			for (i in 0...pixels.length) bitmapData.getPixel32(down ? x : x + i, down ? y + i : y)
		];
		var isEqual = true;

		for (i in 0...pixels.length)
		{
			for (shift in [0, 8, 16, 24])
			{
				if (Math.abs(getChannel(pixels[i], shift) - getChannel(actual[i], shift)) > tolerance) isEqual = false;
			}
		}

		Assert.isTrue(isEqual, "expected " + expected + " but it is " + [for (pixel in actual) StringTools.hex(pixel, 8).toLowerCase()].join(" "), pos);
	}

	private static function getChannel(pixel:Int, shift:Int):Float
	{
		var value = (pixel >> shift) & 0xFF;
		return shift == 24 ? value : value * (pixel >>> 24) / 0xFF;
	}
}
