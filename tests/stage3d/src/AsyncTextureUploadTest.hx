package;

import haxe.Timer;
import openfl.Lib;
import openfl.Vector;
import openfl.display.BitmapData;
import openfl.display3D.Context3D;
import openfl.display3D.IndexBuffer3D;
import openfl.display3D.Program3D;
import openfl.display3D.VertexBuffer3D;
import openfl.display3D.textures.RectangleTexture;
import openfl.display3D.textures.Texture;
import openfl.display3D.textures.TextureBase;
import openfl.errors.Error;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.geom.Rectangle;
import openfl.utils.AGALMiniAssembler;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	`uploadFromBitmapDataAsync()` and `uploadFromByteArrayAsync()` of Texture and RectangleTexture. The expected values are
	what Adobe AIR 32 gives. Where there is no window with a renderer that has Stage3D, nothing is checked.
**/
#if (!flash || air)
class AsyncTextureUploadTest extends Test
{
	private static inline var GREEN:UInt = 0xFF00FF00;
	private static inline var RED:UInt = 0xFFFF0000;
	private static inline var SIZE:Int = 8;

	private var context:Context3D;
	private var indexBuffer:IndexBuffer3D;
	private var program:Program3D;
	private var quad:VertexBuffer3D;
	private var held:Array<TextureBase> = [];

	private static function isSupported():Bool
	{
		#if flash
		return true;
		#else
		return Lib.current.stage != null && Lib.current.stage.context3D != null;
		#end
	}

	@:timeout(20000)
	public function setupClass(async:Async):Void
	{
		if (!isSupported())
		{
			async.done();
			return;
		}

		var stage3D = Lib.current.stage.stage3Ds[0];
		var onCreate:Event->Void = null;
		var onError:ErrorEvent->Void = null;
		var finish = function()
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			async.done();
		};
		onCreate = function(_)
		{
			context = stage3D.context3D;
			context.configureBackBuffer(64, 64, 0, true);
			quad = context.createVertexBuffer(4, 4);
			quad.uploadFromVector(Vector.ofArray(([-1, 1, 0, 0, 1, 1, 1, 0, -1, -1, 0, 1, 1, -1, 1, 1] : Array<Float>)), 0, 4);
			indexBuffer = context.createIndexBuffer(6);
			indexBuffer.uploadFromVector(Vector.ofArray(([0, 1, 2, 2, 1, 3] : Array<UInt>)), 0, 6);
			program = context.createProgram();
			program.upload(new AGALMiniAssembler().assemble("vertex", "mov op, va0\nmov v0, va1"),
				new AGALMiniAssembler().assemble("fragment", "tex oc, v0, fs0 <2d,clamp,nearest,nomip>"));
			finish();
		};
		onError = function(event:ErrorEvent)
		{
			trace("No Context3D: " + event.text);
			finish();
		};
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.addEventListener(ErrorEvent.ERROR, onError);
		stage3D.requestContext3D();
	}

	public function setup():Void
	{
		if (context == null) return;
		for (i in 0...8)
		{
			context.setVertexBufferAt(i, null);
		}
		context.setVertexBufferAt(0, quad, 0, FLOAT_2);
		context.setVertexBufferAt(1, quad, 2, FLOAT_2);
		context.setProgram(program);
	}

	private function skip():Bool
	{
		if (context != null) return false;
		Assert.pass();
		return true;
	}

	// The colors of the texture's four quarters, from the top left to the bottom right, each a letter
	private function draw(texture:TextureBase):String
	{
		setup();
		context.clear(0, 0, 0, 1);
		context.setTextureAt(0, texture);
		context.drawTriangles(indexBuffer);
		context.setTextureAt(0, null);
		var bitmapData = new BitmapData(64, 64, true, 0);
		context.drawToBitmapData(bitmapData);
		var result = "";
		for (y in 0...2)
		{
			for (x in 0...2)
			{
				result += switch (bitmapData.getPixel(16 + 32 * x, 16 + 32 * y))
				{
					case 0x00FF00: "g";
					case 0xFF0000: "r";
					case 0x000000: ".";
					default: "?";
				}
			}
		}
		return result;
	}

	private static function bitmap(color:UInt, width:Int = SIZE, height:Int = SIZE):BitmapData
	{
		return new BitmapData(width, height, true, color);
	}

	// Bytes in the order of a BitmapData
	private static function pixels(color:UInt, count:Int = SIZE * SIZE):ByteArray
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...count)
		{
			bytes.writeUnsignedInt(color);
		}
		return bytes;
	}

	private static function errorOf(f:Void->Void):String
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			return error.errorID + " " + error.message;
		}
		return "none";
	}

	private function texture():Texture
	{
		var texture = context.createTexture(SIZE, SIZE, BGRA, false);
		held.push(texture);
		return texture;
	}

	private function rectangleTexture():RectangleTexture
	{
		var texture = context.createRectangleTexture(SIZE, SIZE, BGRA, false);
		held.push(texture);
		return texture;
	}

	// Waits until each texture has had its events, then for a moment more, and checks what they were and what it holds then
	private function check(async:Async, expected:Array<{texture:TextureBase, events:String, colors:String}>):Void
	{
		var log = [for (one in expected) ""];
		var called = false;
		for (i in 0...expected.length)
		{
			var target = expected[i].texture;
			target.addEventListener(Event.TEXTURE_READY, function(event:Event)
			{
				Assert.isTrue(called);
				Assert.equals(target, event.target);
				Assert.isFalse(event.bubbles);
				Assert.isFalse(event.cancelable);
				log[i] += "ready ";
			});
			target.addEventListener(ErrorEvent.ERROR, function(event:ErrorEvent)
			{
				Assert.isTrue(called);
				Assert.isFalse(event.bubbles);
				Assert.isFalse(event.cancelable);
				log[i] += "error " + event.errorID + " " + event.text + " ";
			});
		}
		called = true;
		Timer.delay(function()
		{
			for (i in 0...expected.length)
			{
				Assert.equals(expected[i].events, StringTools.rtrim(log[i]), "events of " + i + ": " + log[i]);
				if (expected[i].colors != null) Assert.equals(expected[i].colors, draw(expected[i].texture), "colors of " + i);
			}
			async.done();
		}, 500);
	}

	@:timeout(10000)
	public function test_uploadFromBitmapDataAsync(async:Async):Void
	{
		if (skip()) return async.done();

		var plain = texture();
		plain.uploadFromBitmapDataAsync(bitmap(GREEN));
		var rectangle = rectangleTexture();
		rectangle.uploadFromBitmapDataAsync(bitmap(GREEN));

		// the pixels are those at the time of the call
		var later = bitmap(GREEN);
		var changed = texture();
		changed.uploadFromBitmapDataAsync(later);
		var rectangleChanged = rectangleTexture();
		rectangleChanged.uploadFromBitmapDataAsync(later);
		later.fillRect(later.rect, RED);
		var disposed = texture();
		disposed.uploadFromBitmapDataAsync(later);
		later.dispose();

		// one event for each call, and the last one counts
		var twice = texture();
		twice.uploadFromBitmapDataAsync(bitmap(GREEN));
		twice.uploadFromBitmapDataAsync(bitmap(RED));
		var over = rectangleTexture();
		over.uploadFromBitmapData(bitmap(RED));
		over.uploadFromBitmapDataAsync(bitmap(GREEN));

		check(async, [
			{texture: plain, events: "ready", colors: "gggg"},
			{texture: rectangle, events: "ready", colors: "gggg"},
			{texture: changed, events: "ready", colors: "gggg"},
			{texture: rectangleChanged, events: "ready", colors: "gggg"},
			{texture: disposed, events: "ready", colors: "rrrr"},
			{texture: twice, events: "ready ready", colors: "rrrr"},
			{texture: over, events: "ready", colors: "gggg"}
		]);
	}

	@:timeout(10000)
	public function test_uploadFromBitmapDataAsync_size(async:Async):Void
	{
		if (skip()) return async.done();

		// green at the left, red at the right: only what fits is seen
		var large = bitmap(GREEN, SIZE * 2, SIZE * 2);
		large.fillRect(new Rectangle(SIZE, 0, SIZE, SIZE * 2), RED);
		var wide = bitmap(GREEN, SIZE * 2, SIZE);
		wide.fillRect(new Rectangle(SIZE, 0, SIZE, SIZE), RED);
		var high = bitmap(GREEN, SIZE, SIZE * 2);
		high.fillRect(new Rectangle(0, SIZE, SIZE, SIZE), RED);
		var list:Array<{texture:TextureBase, events:String, colors:String}> = [];
		for (source in [large, wide, high])
		{
			var plain = texture();
			plain.uploadFromBitmapDataAsync(source);
			list.push({texture: plain, events: "ready", colors: "gggg"});
			var rectangle = rectangleTexture();
			rectangle.uploadFromBitmapDataAsync(source);
			list.push({texture: rectangle, events: "ready", colors: "gggg"});
		}

		var small = bitmap(GREEN, Std.int(SIZE / 2), Std.int(SIZE / 2));
		var plain = texture();
		plain.uploadFromBitmapDataAsync(small);
		list.push({texture: plain, events: "ready", colors: "g..."});
		var rectangle = rectangleTexture();
		rectangle.uploadFromBitmapDataAsync(small);
		list.push({texture: rectangle, events: "ready", colors: "g..."});

		check(async, list);
	}

	@:timeout(10000)
	public function test_uploadFromBitmapData_size(async:Async):Void
	{
		if (skip()) return async.done();

		var large = bitmap(GREEN, SIZE * 2, SIZE * 2);
		large.fillRect(new Rectangle(SIZE, 0, SIZE, SIZE * 2), RED);
		var list:Array<{texture:TextureBase, events:String, colors:String}> = [];
		// one and a half times as wide, so that rows of the wrong length show
		var wide = bitmap(GREEN, Std.int(SIZE * 1.5), SIZE);
		wide.fillRect(new Rectangle(SIZE, 0, SIZE, SIZE), RED);
		var half = Std.int(SIZE / 2);
		var sources = [large, wide, bitmap(GREEN, half, half), bitmap(GREEN, half, SIZE), bitmap(GREEN, SIZE, half)];
		var expected = ["gggg", "gggg", "g...", "g.g.", "gg.."];
		for (i in 0...sources.length)
		{
			var source = sources[i];
			var colors = expected[i];
			var plain = texture();
			plain.uploadFromBitmapData(source);
			list.push({texture: plain, events: "", colors: colors});
			var rectangle = rectangleTexture();
			rectangle.uploadFromBitmapData(source);
			list.push({texture: rectangle, events: "", colors: colors});
		}

		check(async, list);
	}

	@:timeout(10000)
	public function test_uploadFromByteArrayAsync(async:Async):Void
	{
		if (skip()) return async.done();

		// OpenFL reads the bytes in the order of the GPU's own format, so green is the same in both
		var plain = texture();
		var bytes = pixels(GREEN);
		bytes.position = 100;
		plain.uploadFromByteArrayAsync(bytes, 0);
		Assert.equals(100, bytes.position);
		var rectangle = rectangleTexture();
		rectangle.uploadFromByteArrayAsync(bytes, 0);
		bytes.clear();

		// after an offset, with bytes to spare
		var long = pixels(0, 1);
		long.writeBytes(pixels(GREEN));
		long.writeInt(0);
		var offset = texture();
		offset.uploadFromByteArrayAsync(long, 4);
		var rectangleOffset = rectangleTexture();
		rectangleOffset.uploadFromByteArrayAsync(long, 4);
		var last = texture();
		last.uploadFromByteArrayAsync(long, 8);

		check(async, [
			{texture: plain, events: "ready", colors: "gggg"},
			{texture: rectangle, events: "ready", colors: "gggg"},
			{texture: offset, events: "ready", colors: "gggg"},
			{texture: rectangleOffset, events: "ready", colors: "gggg"},
			{texture: last, events: "ready", colors: null}
		]);
	}

	@:timeout(10000)
	public function test_disposed(async:Async):Void
	{
		if (skip()) return async.done();

		// a bitmap that is gone is an event, not an error of the call, and the texture stays as it was
		var gone = bitmap(GREEN);
		gone.dispose();
		var plain = texture();
		plain.uploadFromBitmapData(bitmap(RED));
		plain.uploadFromBitmapDataAsync(gone);
		var rectangle = rectangleTexture();
		rectangle.uploadFromBitmapData(bitmap(RED));
		rectangle.uploadFromBitmapDataAsync(gone);

		// a texture that is gone gets nothing, and one that goes after the call still has its event
		var before = texture();
		before.dispose();
		before.uploadFromBitmapDataAsync(bitmap(GREEN));
		before.uploadFromBitmapDataAsync(gone);
		before.uploadFromByteArrayAsync(pixels(GREEN), 0);
		#if !flash
		// AIR 32 dispatches the event too, but crashes when the program ends
		var after = texture();
		after.uploadFromBitmapDataAsync(bitmap(GREEN));
		after.dispose();
		#end

		check(async, [
			{texture: plain, events: "error 2015 Error #2015: Invalid BitmapData.", colors: "rrrr"},
			{texture: rectangle, events: "error 2015 Error #2015: Invalid BitmapData.", colors: "rrrr"},
			#if !flash
			{texture: after, events: "ready", colors: null},
			#end
			{texture: before, events: "", colors: null}
		]);
	}

	#if !flash
	@:access(openfl.display3D.textures.TextureBase)
	@:access(openfl.display3D.Context3D)
	#end
	public function test_colorsWithoutBGRA():Void
	{
		if (skip()) return;

		#if !flash
		// as on a device whose OpenGL takes RGBA only, which a browser always does
		var supportsBGRA = TextureBase.__supportsBGRA;
		var format = TextureBase.__textureFormat;
		var internalFormat = TextureBase.__textureInternalFormat;
		TextureBase.__supportsBGRA = false;
		TextureBase.__textureFormat = TextureBase.__textureInternalFormat = context.gl.RGBA;
		// another size, as it keeps its texture else
		context.configureBackBuffer(32, 32, 0, true);
		context.configureBackBuffer(64, 64, 0, true);
		Assert.equals(context.gl.RGBA, context.__backBufferTexture.__format);
		#end

		// A color that is in no texture: if both the upload and the way back swapped red and blue, the rest would not show it
		setup();
		context.clear(1, 0, 0, 1);
		var cleared = new BitmapData(64, 64, true, 0);
		context.drawToBitmapData(cleared);
		Assert.equals(0xFF0000, cleared.getPixel(6, 6));

		var image = bitmap(RED);
		image.fillRect(new Rectangle(0, 0, 4, 4), GREEN);
		var plain = texture();
		plain.uploadFromBitmapData(image);
		Assert.equals("grrr", draw(plain));
		var rectangle = rectangleTexture();
		rectangle.uploadFromBitmapData(image);
		Assert.equals("grrr", draw(rectangle));

		#if (!js || !html5)
		plain.uploadFromByteArray(pixels(RED), 0);
		Assert.equals("rrrr", draw(plain));
		rectangle.uploadFromByteArray(pixels(RED), 0);
		Assert.equals("rrrr", draw(rectangle));
		var bytes = pixels(GREEN, 1);
		bytes.position = 4;
		bytes.writeBytes(pixels(RED));
		plain.uploadFromByteArray(bytes, 4);
		Assert.equals("rrrr", draw(plain));
		#end

		#if !flash
		// what the display list draws
		Assert.equals("grrr", draw(image.getTexture(context)));
		image.setPixel(6, 6, 0x00FF00);
		image.fillRect(new Rectangle(4, 0, 4, 4), 0xFF000000);
		Assert.equals("g.rg", draw(image.getTexture(context)));
		Assert.equals(0x00FF00, image.getPixel(0, 0));
		Assert.equals(0xFF0000, image.getPixel(0, 7));

		TextureBase.__supportsBGRA = supportsBGRA;
		TextureBase.__textureFormat = format;
		TextureBase.__textureInternalFormat = internalFormat;
		context.configureBackBuffer(32, 32, 0, true);
		context.configureBackBuffer(64, 64, 0, true);
		#end
	}

	public function test_errors():Void
	{
		if (skip()) return;

		var plain = texture();
		var rectangle = rectangleTexture();
		var level = "3791 Error #3791: Asynchronous upload is available for miplevel 0 only.";
		var source = "2007 Error #2007: Parameter source must be non-null.";
		var data = "2007 Error #2007: Parameter data must be non-null.";
		var size = "3669 Error #3669: Bad input size.";
		Assert.equals(source, errorOf(function() plain.uploadFromBitmapDataAsync(null)));
		Assert.equals(source, errorOf(function() rectangle.uploadFromBitmapDataAsync(null)));
		Assert.equals(level, errorOf(function() plain.uploadFromBitmapDataAsync(bitmap(GREEN), 1)));
		Assert.equals(level, errorOf(function() plain.uploadFromBitmapDataAsync(null, 1)));
		Assert.equals(data, errorOf(function() plain.uploadFromByteArrayAsync(null, 0)));
		Assert.equals(data, errorOf(function() rectangle.uploadFromByteArrayAsync(null, 0)));
		Assert.equals(level, errorOf(function() plain.uploadFromByteArrayAsync(null, 0, 1)));
		Assert.equals(level, errorOf(function() plain.uploadFromByteArrayAsync(pixels(GREEN), 0, 1)));

		var short = pixels(GREEN, SIZE * SIZE - 1);
		short.writeByte(0);
		short.writeByte(0);
		short.writeByte(0);
		Assert.equals(size, errorOf(function() plain.uploadFromByteArrayAsync(short, 0)));
		Assert.equals(size, errorOf(function() rectangle.uploadFromByteArrayAsync(short, 0)));
		Assert.equals(size, errorOf(function() plain.uploadFromByteArrayAsync(pixels(GREEN), 1)));
		Assert.equals(size, errorOf(function() rectangle.uploadFromByteArrayAsync(pixels(GREEN), 1)));
		Assert.equals(size, errorOf(function() plain.uploadFromByteArrayAsync(pixels(GREEN), 0xFFFFFFFF)));

		// a texture that is gone still looks at what it is given
		plain.dispose();
		Assert.equals(source, errorOf(function() plain.uploadFromBitmapDataAsync(null)));
		Assert.equals(level, errorOf(function() plain.uploadFromBitmapDataAsync(bitmap(GREEN), 1)));
		Assert.equals(data, errorOf(function() plain.uploadFromByteArrayAsync(null, 0)));
	}
}
#else
class AsyncTextureUploadTest extends Test {}
#end
