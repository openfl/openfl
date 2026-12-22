package;

import openfl.display.BitmapData;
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

	#if !flash
	/**
		Draws objects one after the other into the same texture.
	**/
	public static function drawAll(sources:Array<IBitmapDrawable>, width:Int, height:Int, ?background:Int):BitmapData
	{
		var context = Lib.current.stage.context3D;
		var texture = context.createRectangleTexture(width, height, BGRA, true);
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
		Compares the pixels from `x`, `y` to the right, given in hexadecimal, or those down from there. Each
		channel may be one off, as OpenGL may round the other way.
	**/
	public static function equalPixels(expected:String, bitmapData:BitmapData, x:Int, y:Int, down:Bool = false, ?pos:haxe.PosInfos):Void
	{
		var pixels = expected.split(" ");
		var actual = [
			for (i in 0...pixels.length) bitmapData.getPixel32(down ? x : x + i, down ? y + i : y)
		];
		var isEqual = true;

		for (i in 0...pixels.length)
		{
			var pixel = Std.parseInt("0x" + pixels[i]);

			for (shift in [0, 8, 16, 24])
			{
				if (Math.abs(((pixel >> shift) & 0xFF) - ((actual[i] >> shift) & 0xFF)) > 1) isEqual = false;
			}
		}

		Assert.isTrue(isEqual, "expected " + expected + " but it is " + [for (pixel in actual) StringTools.hex(pixel, 8).toLowerCase()].join(" "), pos);
	}
}
