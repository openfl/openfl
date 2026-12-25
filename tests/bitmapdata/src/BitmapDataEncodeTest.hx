package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.JPEGEncoderOptions;
import openfl.display.JPEGXREncoderOptions;
import openfl.display.Loader;
import openfl.display.PNGEncoderOptions;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.geom.Rectangle;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils.Object;
import utest.Assert;
import utest.Async;
import utest.Test;

// The expected values are what AIR 32 gives
class BitmapDataEncodeTest extends Test
{
	/** Every pixel's red is its x, and its green its y. **/
	private static function numbered(transparent:Bool = true):BitmapData
	{
		var bitmapData = new BitmapData(8, 8, transparent, 0);
		for (y in 0...8)
		{
			for (x in 0...8)
			{
				bitmapData.setPixel32(x, y, 0xFF000000 | (x << 16) | (y << 8));
			}
		}
		return bitmapData;
	}

	private static function errorOf(bitmapData:BitmapData, rect:Rectangle, compressor:Object, byteArray:ByteArray = null):String
	{
		try
		{
			bitmapData.encode(rect, compressor, byteArray);
		}
		catch (error:Error)
		{
			return error.name + " " + error.errorID + " " + error.message;
		}
		return "none";
	}

	/** The width and the height that a PNG file says, as in "3x4". **/
	private static function sizeOf(png:ByteArray):String
	{
		png.endian = Endian.BIG_ENDIAN;
		png.position = 16;
		return png.readInt() + "x" + png.readInt();
	}

	public function test_rect()
	{
		var bitmapData = numbered();
		var areas:Array<Array<Float>> = [
			[0, 0, 8, 8],
			[1, 2, 3, 4],
			[-2, -3, 5, 5],
			[6, 5, 20, 20],
			[7, 7, 1, 1],
			[1.4, 1.4, 3.4, 2.4],
			[1.6, 1.6, 3.6, 2.6],
			[0.4, 0.4, 0.4, 0.4],
			[7.4, 7.4, 3, 3],
			[1.5, 1.5, 3.5, 3.5],
			[2.5, 2.5, 2, 2],
			[-1.5, -1.5, 4, 4]
		];
		var sizes = [
			"8x8", "3x4", "3x2", "2x3", "1x1", "4x3", "3x2", "1x1", "1x1", "3x3", "2x2", "2x2"
		];
		for (i in 0...areas.length)
		{
			var area = areas[i];
			var png = bitmapData.encode(new Rectangle(area[0], area[1], area[2], area[3]), new PNGEncoderOptions());
			Assert.equals(sizes[i], sizeOf(png), area.join(","));
		}
	}

	public function test_rect_empty()
	{
		var bitmapData = numbered();
		var areas:Array<Array<Float>> = [
			[0, 0, 0, 0],
			[4, 4, 0, 2],
			[4, 4, 2, 0],
			[4, 4, -2, -2],
			[0, 0, 4, Math.NaN],
			#if flash
			[8, 0, 1, 1],
			[0, 8, 1, 1],
			[-5, 0, 5, 3],
			[0, -5, 3, 5],
			[0.6, 0.6, 0.6, 0.6],
			[7.6, 7.6, 3, 3],
			[Math.NaN, 0, 4, 4],
			#end
		];
		for (area in areas)
		{
			var rect = new Rectangle(area[0], area[1], area[2], area[3]);
			Assert.equals("ArgumentError 2006 Error #2006: The supplied index is out of bounds.", errorOf(bitmapData, rect, new PNGEncoderOptions()),
				area.join(","));
			#if flash
			// before the compressor is looked at, but after null is
			Assert.equals("ArgumentError 2006 Error #2006: The supplied index is out of bounds.", errorOf(bitmapData, rect, {}));
			Assert.equals("TypeError 2007 Error #2007: Parameter compressor must be non-null.", errorOf(bitmapData, rect, null));
			#end
		}
	}

	#if !flash
	public function test_rect_outside()
	{
		// Flash refuses these. OpenFL gives an image of the area's size, as it always has, and what is not in
		// the BitmapData is transparent
		var areas:Array<Array<Float>> = [
			[8, 0, 1, 1],
			[0, 8, 1, 1],
			[-5, 0, 5, 3],
			[0, -5, 3, 5],
			[7.6, 7.6, 3, 3],
			[20, 20, 2.1, 1.1]
		];
		var sizes = [[1, 1], [1, 1], [5, 3], [3, 5], [3, 3], [3, 2]];

		for (transparent in [true, false])
		{
			var bitmapData = numbered(transparent);

			for (i in 0...areas.length)
			{
				var png = bitmapData.encode(new Rectangle(areas[i][0], areas[i][1], areas[i][2], areas[i][3]), new PNGEncoderOptions());
				Assert.equals(sizes[i].join("x"), sizeOf(png), areas[i].join(","));
				var empty = new BitmapData(sizes[i][0], sizes[i][1], true, 0);
				assertBytes(empty.encode(empty.rect, new PNGEncoderOptions()), png, areas[i].join(","));
			}

			// A corner of a pixel stands for one
			var png = bitmapData.encode(new Rectangle(0.6, 0.6, 0.6, 0.6), new PNGEncoderOptions());
			var pixel = new BitmapData(1, 1, true, 0xFF010100);
			assertBytes(pixel.encode(pixel.rect, new PNGEncoderOptions()), png);
		}

		Assert.isNull(numbered().encode(new Rectangle(9, 9, 1, 1), {}));
		Assert.isNull(numbered().encode(new Rectangle(0, 0, 0, 0), null));
	}

	private static function assertBytes(expected:ByteArray, actual:ByteArray, ?message:String, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(Std.string([for (i in 0...expected.length) expected[i]]), Std.string([for (i in 0...actual.length) actual[i]]), message, pos);
	}
	#end

	private function checkPixels(area:Rectangle, transparent:Bool, first:Int, last:Int, async:Async):Void
	{
		var loader = new Loader();
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_)
		{
			var result = cast(loader.content, Bitmap).bitmapData;
			Assert.equals(StringTools.hex(first), StringTools.hex(result.getPixel(0, 0)));
			Assert.equals(StringTools.hex(last), StringTools.hex(result.getPixel(result.width - 1, result.height - 1)));
			async.done();
		});
		loader.loadBytes(numbered(transparent).encode(area, new PNGEncoderOptions()));
	}

	@:timeout(5000)
	public function test_pixels(async:Async)
	{
		checkPixels(new Rectangle(0, 0, 8, 8), true, 0x000000, 0x070700, async);
	}

	@:timeout(5000)
	public function test_pixels_part(async:Async)
	{
		checkPixels(new Rectangle(1, 2, 3, 4), true, 0x010200, 0x030500, async);
	}

	@:timeout(5000)
	public function test_pixels_opaquePart(async:Async)
	{
		checkPixels(new Rectangle(2.5, 1.6, 2, 3.6), false, 0x020200, 0x030400, async);
	}

	@:timeout(5000)
	public function test_pixels_outside(async:Async)
	{
		checkPixels(new Rectangle(-2, -3, 5, 5), true, 0x000000, 0x020100, async);
	}

	public function test_byteArray()
	{
		var bitmapData = numbered();
		var alone = bitmapData.encode(bitmapData.rect, new PNGEncoderOptions());
		Assert.equals(alone.length, alone.position);

		var byteArray = new ByteArray();
		byteArray.writeInt(-1);
		byteArray.position = 1;
		Assert.equals(byteArray, bitmapData.encode(bitmapData.rect, new PNGEncoderOptions(), byteArray));
		Assert.isTrue(byteArray.length == alone.length + 1);
		Assert.equals(byteArray.length, byteArray.position);
		Assert.equals(0xFF, byteArray[0]);
		Assert.equals(0x89, byteArray[1]);
		Assert.equals(0x50, byteArray[2]);

		var jpeg = bitmapData.encode(bitmapData.rect, new JPEGEncoderOptions());
		Assert.equals(0xFF, jpeg[0]);
		Assert.equals(0xD8, jpeg[1]);
	}

	public function test_jpegQuality()
	{
		var bitmapData = new BitmapData(64, 64, false, 0);
		bitmapData.noise(1);
		var lengths = [for (quality in [0, 50, 80, 100]) (bitmapData.encode(bitmapData.rect, new JPEGEncoderOptions(quality)).length : Int)];
		Assert.isTrue(lengths[0] < lengths[1]);
		Assert.isTrue(lengths[1] < lengths[2]);
		Assert.isTrue(lengths[2] < lengths[3]);
		var usual:Int = bitmapData.encode(bitmapData.rect, new JPEGEncoderOptions()).length;
		Assert.equals(lengths[2], usual);

		for (quality in [-1, 101, 500])
		{
			var byteArray = new ByteArray();
			#if flash
			Assert.equals("RangeError 2006 Error #2006: The supplied index is out of bounds.",
				errorOf(bitmapData, bitmapData.rect, new JPEGEncoderOptions(quality), byteArray));
			Assert.isTrue(byteArray.length == 0);
			#else
			// OpenFL takes any quality, as it always has
			Assert.equals(byteArray, bitmapData.encode(bitmapData.rect, new JPEGEncoderOptions(quality), byteArray));
			Assert.equals(0xFF, byteArray[0]);
			Assert.equals(0xD8, byteArray[1]);
			#end
		}
	}

	public function test_null()
	{
		var bitmapData = numbered();
		#if flash
		Assert.equals("TypeError 2007 Error #2007: Parameter rectangle must be non-null.", errorOf(bitmapData, null, new PNGEncoderOptions()));
		Assert.equals("TypeError 2007 Error #2007: Parameter rectangle must be non-null.", errorOf(bitmapData, null, null));
		Assert.equals("TypeError 2007 Error #2007: Parameter compressor must be non-null.", errorOf(bitmapData, bitmapData.rect, null));
		#else
		// OpenFL gives nothing, as it always has
		var byteArray = new ByteArray();
		Assert.isNull(bitmapData.encode(null, new PNGEncoderOptions(), byteArray));
		Assert.isNull(bitmapData.encode(null, null, byteArray));
		Assert.isNull(bitmapData.encode(bitmapData.rect, null, byteArray));
		Assert.isTrue(byteArray.length == 0);
		#end
	}

	public function test_compressor()
	{
		var bitmapData = numbered();
		var byteArray = new ByteArray();
		byteArray.writeByte(1);
		var compressors:Array<Object> = [{}, "png", new Rectangle()];
		#if !flash
		// AIR has an encoder for it, and refuses only a color space that there is not
		compressors.push(new JPEGXREncoderOptions());
		#end
		compressors.push(new JPEGXREncoderOptions(20, cast "bogus"));
		for (compressor in compressors)
		{
			#if flash
			Assert.equals("ArgumentError 2004 Error #2004: One of the parameters is invalid.",
				errorOf(bitmapData, bitmapData.rect, compressor, byteArray));
			#else
			// OpenFL gives nothing, as it always has
			Assert.isNull(bitmapData.encode(bitmapData.rect, compressor, byteArray));
			#end
		}
		Assert.isTrue(byteArray.length == 1);
		Assert.isTrue(byteArray.position == 1);
	}

	public function test_disposed()
	{
		var bitmapData = numbered();
		bitmapData.dispose();
		#if flash
		Assert.equals("ArgumentError 2015 Error #2015: Invalid BitmapData.", errorOf(bitmapData, new Rectangle(0, 0, 1, 1), new PNGEncoderOptions()));
		Assert.equals("ArgumentError 2015 Error #2015: Invalid BitmapData.", errorOf(bitmapData, null, null));
		#else
		// OpenFL gives nothing, as it always has
		Assert.isNull(bitmapData.encode(new Rectangle(0, 0, 1, 1), new PNGEncoderOptions()));
		Assert.isNull(bitmapData.encode(null, null));
		#end
	}

	#if !flash
	public function test_notReadable()
	{
		// a BitmapData whose pixels are only on the graphics card has none to compress
		var bitmapData = numbered();
		bitmapData.disposeImage();
		Assert.isNull(bitmapData.encode(new Rectangle(0, 0, 1, 1), new PNGEncoderOptions()));
	}
	#end
}
