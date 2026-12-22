package openfl.media._internal;

#if !flash
import openfl.display.BitmapData;
#if lime
import lime.graphics.Image;
import lime.graphics.ImageBuffer;
#end
#if (lime >= "8.4.0")
import lime.media.VideoFrame;
import lime.utils.UInt8Array;
#end
#if (js && html5)
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
import js.Browser;
#end

/**
	The newest picture of a camera or a video, for all that show it. On native
	targets it holds the pixels. On HTML5 it holds the element that shows
	them, as reading pixels from the browser is slow.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class VideoPicture
{
	public var element:Dynamic;
	public var height:Int = 0;

	// Called with each picture
	public var onChange:Array<Void->Void> = [];

	// Goes up with each picture, so whoever shows it knows when to draw again
	public var version:Int = 0;
	public var width:Int = 0;

	private var __bitmapData:BitmapData;
	#if (js && html5)
	private var __bitmapDataVersion:Int = 0;
	private var __canvas:CanvasElement;
	#elseif (lime >= "8.4.0")
	private var __data:UInt8Array;
	#end

	public function new() {}

	#if (lime >= "8.4.0")
	// Takes a frame in the BGRA format, whose data then belongs to the picture
	public function setFrame(frame:VideoFrame):Void
	{
		#if (js && html5)
		element = frame.src;
		#else
		if (__data != frame.data || width != frame.width || height != frame.height)
		{
			__data = frame.data;
			// Lime's frames are opaque, and larger data than the picture needs does no harm
			__bitmapData = BitmapData.fromImage(new Image(new ImageBuffer(__data, frame.width, frame.height, 32, BGRA32)), false);
		}
		else
		{
			__bitmapData.image.version++;
		}
		#end

		width = frame.width;
		height = frame.height;
		version++;

		for (listener in onChange.copy())
		{
			listener();
		}
	}
	#end

	// Forgets the picture, which frees the memory of it
	public function clear():Void
	{
		element = null;
		__bitmapData = null;
		#if (!(js && html5) && lime >= "8.4.0")
		__data = null;
		#end
		version++;
	}

	// A picture that stays as this one is now
	public function clone():VideoPicture
	{
		var picture = new VideoPicture();
		var bitmapData = getBitmapData();
		if (bitmapData != null) picture.__bitmapData = bitmapData.clone();
		picture.width = width;
		picture.height = height;
		picture.version = 1;
		return picture;
	}

	// The picture as it is now, or `null` when there was none yet
	public function getBitmapData():BitmapData
	{
		#if (js && html5)
		// A stream that was closed has no size any more
		if (version > __bitmapDataVersion && width > 0 && element != null)
		{
			var canvas:CanvasElement = cast Browser.document.createElement("canvas");
			canvas.width = width;
			canvas.height = height;
			canvas.getContext2d().drawImage(element, 0, 0, width, height);
			__bitmapData = BitmapData.fromCanvas(canvas, false);
			__bitmapDataVersion = version;
		}
		#end
		return __bitmapData;
	}

	// The brightness, from 0 to 255, of points spread over the picture
	public function getBrightness(columns:Int, rows:Int):Array<Int>
	{
		var result = [];

		#if (js && html5)
		if (element == null) return result;

		if (__canvas == null) __canvas = cast Browser.document.createElement("canvas");
		if (__canvas.width != columns) __canvas.width = columns;
		if (__canvas.height != rows) __canvas.height = rows;

		var context:CanvasRenderingContext2D = __canvas.getContext("2d", {willReadFrequently: true});
		context.drawImage(element, 0, 0, columns, rows);
		var pixels = context.getImageData(0, 0, columns, rows).data;

		for (i in 0...columns * rows)
		{
			var j = i * 4;
			result.push((pixels[j] + 2 * pixels[j + 1] + pixels[j + 2]) >> 2);
		}
		#elseif (lime >= "8.4.0")
		if (__data == null) return result;

		for (row in 0...rows)
		{
			var line = Std.int((row + 0.5) * height / rows) * width;
			for (column in 0...columns)
			{
				var j = (line + Std.int((column + 0.5) * width / columns)) * 4;
				// hxcpp does not see that they are integers in a debug build
				var blue:Int = __data[j];
				var green:Int = __data[j + 1];
				var red:Int = __data[j + 2];
				result.push((blue + 2 * green + red) >> 2);
			}
		}
		#end

		return result;
	}
}
#end
