package;

#if lime_cairo
import lime.graphics.cairo.Cairo;
#end
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.PNGEncoderOptions;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.Lib;
import openfl.system.Capabilities;
import openfl.utils.ByteArray;
import openfl.Vector;
import utest.Assert;
import utest.Async;
import utest.Test;
import Scenes.Scene;
#if !flash
import haxe.io.Bytes;
#end

/**
	Compares what is drawn of each scene with the picture that AIR 32 has drawn of it. See README.md.
**/
class PicturesTest extends Test
{
	// How far a channel may be from AIR's before its pixel differs: more than rounding makes out, and less than can be seen
	private static inline var STEP:Int = 8;

	@:timeout(60000)
	public function test_scenes(async:Async):Void
	{
		var renderer = getRenderer();
		if (renderer == null)
		{
			Assert.pass();
			async.done();
			return;
		}

		Pictures.embed();
		var pictures:Map<String, BitmapData> = new Map();
		var waiting = Scenes.ALL.length;
		for (scene in Scenes.ALL)
		{
			// The picture loads later in the browser and in AIR
			var bytes = ByteArray.fromBytes(haxe.Resource.getBytes("pictures/" + scene.name + ".png"));
			BitmapData.loadFromBytes(bytes).onComplete(function(bitmapData)
			{
				pictures.set(scene.name, bitmapData);
				if (--waiting > 0) return;
				for (scene in Scenes.ALL) check(scene, pictures.get(scene.name), renderer);
				async.done();
			}).onError(function(error)
			{
				Assert.fail(scene.name + ".png: " + error);
			});
		}
	}

	private function check(scene:Scene, picture:BitmapData, renderer:String):Void
	{
		#if !flash
		var stage = Lib.current.stage;
		// Without a display, older versions of Lime have a window without a size
		if (scene.needsWindow == true && (stage == null || stage.window == null || stage.window.width != Scenes.WIDTH)) return;
		#end

		var expected = picture.getVector(picture.rect);
		var object = scene.create();
		var difference:Difference = null;
		var drawn:BitmapData = null;
		#if !flash
		var firstFrame:Bytes = null;
		#end

		// The second frame draws from what the first one has kept
		for (frame in 0...2)
		{
			var bitmapData = drawOnStage(object);
			#if !flash
			// Most second frames are the same, and comparing them takes long in Neko
			var bytes:Bytes = bitmapData.getPixels(bitmapData.rect);
			if (firstFrame != null && bytes.compare(firstFrame) == 0) continue;
			firstFrame = bytes;
			#end
			var frameDifference = compare(expected, bitmapData.getVector(bitmapData.rect));
			if (difference != null && frameDifference.share <= difference.share) continue;
			difference = frameDifference;
			drawn = bitmapData;
		}

		// AIR draws its own pictures again
		var isRight = #if flash difference.share == 0 #else difference.share <= scene.share && difference.patch <= scene.patch #end;
		var numbers = scene.name + " in " + renderer + ": " + Math.round(difference.share * 100) / 100 + "% of the pixels differ, the largest patch is "
			+ difference.patch;
		var fault:Scenes.Fault = null;
		#if !flash
		if (scene.faults != null) for (item in scene.faults) if (item.renderers.indexOf(renderer) != -1) fault = item;
		#end

		if (fault != null)
		{
			Assert.isFalse(isRight, numbers + ". This is right now, so take its fault off the list: " + fault.what);
		}
		else
		{
			Assert.isTrue(isRight, numbers + ". The bounds are " + scene.share + "% and " + scene.patch);
		}

		#if keep_pictures
		trace(numbers);
		keep(scene.name + "-" + renderer, picture, drawn, difference);
		#else
		if (!isRight && fault == null) keep(scene.name + "-" + renderer, picture, drawn, difference);
		#end
	}

	/**
		What draws the stage, or null where that can't be compared.
	**/
	private static function getRenderer():String
	{
		#if flash
		// Later versions draw some of it in another way
		return Capabilities.version.indexOf(" 32,") != -1 ? "AIR" : null;
		#else
		var stage = Lib.current.stage;
		// Without a window, draw() draws in software
		if (stage == null || stage.window == null) return #if html5 "canvas" #else "Cairo" #end;
		// A point is more than one pixel there, and AIR's has one
		if (stage.window.scale != 1) return null;

		return switch (stage.window.context.type)
		{
			case OPENGL, OPENGLES: "OpenGL";
			case WEBGL: "WebGL";
			case CAIRO: "Cairo";
			case CANVAS: "canvas";
			default: null;
		}
		#end
	}

	/**
		What the stage shows of an object that is put on it.
	**/
	@:access(lime.graphics.RenderContext)
	@:access(openfl.display.Stage)
	public static function drawOnStage(object:DisplayObject):BitmapData
	{
		var bitmapData = new BitmapData(Scenes.WIDTH, Scenes.HEIGHT, false, 0xFFFFFF);
		var stage = Lib.current.stage;

		#if flash
		stage.addChild(object);
		bitmapData.draw(stage);
		stage.removeChild(object);
		#else
		if (stage == null || stage.window == null)
		{
			bitmapData.draw(object);
			return bitmapData;
		}

		#if lime_cairo
		// A window that is drawn in software has no pixels to read before it is shown
		var context = stage.window.context;
		var cairo = context.cairo;
		if (context.type == CAIRO) context.cairo = new Cairo(bitmapData.getSurface());
		#end

		stage.addChild(object);
		stage.__forceRender = true;
		stage.__render(stage.window.context);
		stage.__forceRender = false;
		stage.removeChild(object);

		#if lime_cairo
		if (context.type == CAIRO)
		{
			context.cairo.target.flush();
			context.cairo = cairo;
			return bitmapData;
		}
		#end

		var image = stage.window.readPixels(new lime.math.Rectangle(0, 0, Scenes.WIDTH, Scenes.HEIGHT));
		bitmapData.copyPixels(BitmapData.fromImage(image), bitmapData.rect, new Point());
		#end

		return bitmapData;
	}

	/**
		The percentage of pixels that differ, and the side of the largest square of them.
	**/
	private static function compare(expected:Vector<UInt>, actual:Vector<UInt>):Difference
	{
		var count = 0;
		var patch = 0;
		var pixels = [for (i in 0...expected.length) false];
		var above = [for (x in 0...Scenes.WIDTH + 1) 0];

		for (y in 0...Scenes.HEIGHT)
		{
			var corner = 0;
			for (x in 0...Scenes.WIDTH)
			{
				var size = 0;
				var i = y * Scenes.WIDTH + x;
				if (expected[i] != actual[i] && (!isNear(expected[i], actual, x, y) || !isNear(actual[i], expected, x, y)))
				{
					pixels[i] = true;
					count++;
					size = above[x + 1];
					if (above[x] < size) size = above[x];
					if (corner < size) size = corner;
					if (++size > patch) patch = size;
				}
				corner = above[x + 1];
				above[x + 1] = size;
			}
		}

		return {share: count * 100 / expected.length, patch: patch, pixels: pixels};
	}

	/**
		Whether a color is among those that another picture has at a place or next to it, or between them. Edges and letters
		are smoothed differently by each renderer, and this lets them.
	**/
	private static function isNear(color:Int, picture:Vector<UInt>, x:Int, y:Int):Bool
	{
		if (isClose(color, picture[y * Scenes.WIDTH + x])) return true;

		var left = x > 0 ? x - 1 : x;
		var right = x < Scenes.WIDTH - 1 ? x + 2 : x + 1;
		var top = y > 0 ? y - 1 : y;
		var bottom = y < Scenes.HEIGHT - 1 ? y + 2 : y + 1;

		var shift = 16;
		while (shift >= 0)
		{
			var channel = (color >> shift) & 0xFF;
			var min = 0xFF;
			var max = 0;
			for (row in top...bottom)
			{
				for (column in left...right)
				{
					var value = ((picture[row * Scenes.WIDTH + column] : Int) >> shift) & 0xFF;
					if (value < min) min = value;
					if (value > max) max = value;
				}
			}
			if (channel < min - STEP || channel > max + STEP) return false;
			shift -= 8;
		}
		return true;
	}

	private static function isClose(color:Int, other:Int):Bool
	{
		return Math.abs(((color >> 16) & 0xFF) - ((other >> 16) & 0xFF)) <= STEP
			&& Math.abs(((color >> 8) & 0xFF) - ((other >> 8) & 0xFF)) <= STEP
			&& Math.abs((color & 0xFF) - (other & 0xFF)) <= STEP;
	}

	/**
		AIR's picture, what was drawn, and where they differ, side by side: in bin/differences, or at the end of the page.
	**/
	private static function keep(name:String, picture:BitmapData, drawn:BitmapData, difference:Difference):Void
	{
		#if !flash
		var width = Scenes.WIDTH;
		var sheet = new BitmapData(width * 3 + 20, Scenes.HEIGHT, false, 0x808080);
		sheet.copyPixels(picture, picture.rect, new Point());
		sheet.copyPixels(drawn, drawn.rect, new Point(width + 10, 0));
		sheet.fillRect(new Rectangle(width * 2 + 20, 0, width, Scenes.HEIGHT), 0xFFFFFFFF);
		for (i in 0...difference.pixels.length)
		{
			if (difference.pixels[i]) sheet.setPixel(width * 2 + 20 + i % width, Std.int(i / width), 0xD00000);
		}

		#if (js && html5)
		var image = js.Browser.document.createImageElement();
		image.alt = name;
		lime._internal.graphics.ImageCanvasUtil.convertToCanvas(sheet.image);
		image.src = sheet.image.src.toDataURL("image/png");
		js.Browser.document.body.appendChild(image);
		#elseif sys
		var folder = haxe.io.Path.join([Pictures.getFolder(), "../bin/differences"]);
		sys.FileSystem.createDirectory(folder);
		sys.io.File.saveBytes(folder + "/" + name + ".png", sheet.encode(sheet.rect, new PNGEncoderOptions()));
		#end
		#end
	}
}

private typedef Difference =
{
	var share:Float;
	var patch:Int;
	var pixels:Array<Bool>;
}
