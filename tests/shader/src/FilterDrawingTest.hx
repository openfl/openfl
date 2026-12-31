package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Shader;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;
import openfl.filters.ConvolutionFilter;
import openfl.filters.DisplacementMapFilter;
import openfl.filters.DisplacementMapFilterMode;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.filters.GradientBevelFilter;
import openfl.filters.GradientGlowFilter;
import openfl.filters.ShaderFilter;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.Lib;
import openfl.text.TextField;
import openfl.text.TextFormat;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.display.OpenGLRenderer;
import openfl.display._internal.Context3DShaderRunner;
#end

/**
	What filters give with the renderer that draws them with shaders. AIR blurs with other weights, but as evenly.
**/
class FilterDrawingTest extends Test
{
	private static function createSquare(x:Int, y:Int, size:Int, color:Int):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(color);
		shape.graphics.drawRect(x, y, size, size);
		return shape;
	}

	private static function getAlphas(bitmapData:BitmapData, x:Int, from:Int, to:Int):Array<Int>
	{
		return [for (y in from...to) bitmapData.getPixel32(x, y) >>> 24];
	}

	public function test_blurIsEven()
	{
		if (TestDrawing.skip()) return;

		// BitmapData.draw() does not smooth unless it is told to, which is not about filters
		for (blur in [2, 3, 4, 8])
		{
			var container = new Sprite();
			var square = createSquare(20, 20, 8, 0xFF0000);
			square.filters = [new BlurFilter(blur, blur, 2)];
			container.addChild(square);

			var alphas = getAlphas(TestDrawing.draw(container, 48, 48), 24, 4, 44);
			for (i in 0...20)
			{
				Assert.isTrue(Math.abs(alphas[i] - alphas[39 - i]) <= 2, "blur " + blur + ": " + alphas.join(" "));
			}
			Assert.isTrue(alphas[15] > 0 && alphas[15] < 128, "blur " + blur + ": " + alphas.join(" "));
		}
	}

	public function test_shadowEndsAtItsEdge()
	{
		if (TestDrawing.skip()) return;

		// Above a shadow that lies lower there is nothing, whichever part of the filter's result is wanted
		for (kind in ["shadow", "knockout", "hideObject"])
		{
			var container = new Sprite();
			var square = createSquare(20, 20, 8, 0xFF0000);
			var filter = new DropShadowFilter(16, 90, 0xFF00FF, 1, 4, 4, 2, 3);
			filter.knockout = (kind == "knockout");
			filter.hideObject = (kind == "hideObject");
			square.filters = [filter];
			container.addChild(square);

			var bitmapData = TestDrawing.draw(container, 48, 60);
			Assert.equals([for (y in 14...28) 0].join(" "), getAlphas(bitmapData, 18, 14, 28).join(" "), kind);
			TestDrawing.equalPixels("ffff00ff", bitmapData, 24, 40);
			TestDrawing.equalPixels(kind == "shadow" ? "ffff0000" : "00000000", bitmapData, 24, 22);
		}
	}

	public function test_noBlur()
	{
		if (TestDrawing.skip()) return;

		// AIR 32 gives these pixels. What has no blur has its color, alpha and strength still
		var distance = 6 * Math.sqrt(2) + 0.01;
		check("00000000 ffff0000 ffff0000 ffff0000 ff0000ff ff0000ff 00000000", new DropShadowFilter(distance, 45, 0x0000FF, 1, 0, 0));
		check("00000000 ffff0000 ffff0000 ffff0000 7f0000ff 7f0000ff 00000000", new DropShadowFilter(distance, 45, 0x0000FF, 0.5, 0, 0));
		check("00000000 ffff0000 ffff0000 ffff0000 3f0000ff 3f0000ff 00000000", new DropShadowFilter(distance, 45, 0x0000FF, 0.5, 0, 0, 0.5));
		check("00000000 ff80007f ff80007f ffff0000 00000000 00000000 00000000",
			new DropShadowFilter(distance, 45, 0x0000FF, 0.5, 0, 0, 1, 1, true));
		check("00000000 00000000 00000000 00000000 7f0000ff 7f0000ff 00000000",
			new DropShadowFilter(distance, 45, 0x0000FF, 0.5, 0, 0, 1, 1, false, true));
		check("00000000 00000000 00000000 7f0000ff 7f0000ff 7f0000ff 00000000",
			new DropShadowFilter(distance, 45, 0x0000FF, 0.5, 0, 0, 1, 1, false, false, true));
		check("00000000 ffff0000 ffff0000 ffff0000 00000000 00000000 00000000", new GlowFilter(0x0000FF, 0.5, 0, 0, 1));
		check("00000000 ffff0000 ffff0000 ffff0000 00000000 00000000 00000000", new GlowFilter(0x0000FF, 0.5, 0, 0, 1, 1, true));
		check("7f0000ff ffff0000 ffff0000 ffff0000", new GlowFilter(0x0000FF, 0.5, 8, 8, 100));
	}

	public function test_bevelWithoutStrength()
	{
		if (TestDrawing.skip()) return;

		check("00000000 ffff0000 ffff0000 ffff0000 00000000 00000000 00000000", new BevelFilter(4, 45, 0xFFFFFF, 1, 0x000000, 1, 4, 4, 0));

		var bevel = new BevelFilter(4, 45, 0xFFFFFF, 1, 0x000000, 1, 4, 4, 1);
		bevel.strength = 0;
		check("00000000 ffff0000 ffff0000 ffff0000 00000000 00000000 00000000", bevel);
	}

	public function test_innerSetLater()
	{
		if (TestDrawing.skip()) return;

		var shadow = new DropShadowFilter(6 * Math.sqrt(2) + 0.01, 45, 0x0000FF, 0.5, 0, 0);
		shadow.inner = true;
		check("00000000 ff80007f ff80007f ffff0000 00000000 00000000 00000000", shadow);
		shadow.inner = false;
		check("00000000 ffff0000 ffff0000 ffff0000 7f0000ff 7f0000ff 00000000", shadow);

		var glow = new GlowFilter(0x0000FF, 0.5, 8, 8, 100);
		glow.inner = true;
		check("00000000 ff80007f", glow);
	}

	public function test_gradientFilters()
	{
		if (TestDrawing.skip()) return;

		// AIR 32 gives these pixels
		var distance = 6 * Math.sqrt(2) + 0.01;
		var glow = [0x00FF00, 0x0000FF];
		check("00000000 ffff0000 ffff0000 ffff0000 ff0000ff ff0000ff 00000000",
			new GradientGlowFilter(distance, 45, glow, [0, 1], [0, 255], 0, 0, 1, 1, "outer"));
		check("00000000 ffff0000 ffff0000 ff80007f 00000000 00000000 00000000",
			new GradientGlowFilter(distance, 45, glow, [0, 0.5], [0, 255], 0, 0, 1, 1, "inner"));
		check("00000000 ffff0000 ffff0000 ff80007f 7f0000ff 7f0000ff 00000000",
			new GradientGlowFilter(distance, 45, glow, [0, 0.5], [0, 255], 0, 0, 1, 1, "full"));
		check("00000000 00000000 00000000 7f0000ff 7f0000ff 7f0000ff 00000000",
			new GradientGlowFilter(distance, 45, glow, [0, 0.5], [0, 255], 0, 0, 1, 1, "full", true));
		check("00000000 00000000 00000000 00000000 7f00807e 7f00807e 00000000",
			new GradientGlowFilter(distance, 45, glow, [0, 1], [0, 255], 0, 0, 0.5, 1, "outer", true));

		var bevel = [0x0000FF, 0x00FF00, 0x000000];
		check("00000000 ff000000 ffff0000 ffffffff 00000000 00000000 00000000",
			new GradientBevelFilter(distance, 45, [0xFFFFFF, 0x00FF00, 0x000000], [1, 0, 1], [0, 128, 255], 0, 0, 1, 1, "inner"));
		check("7f000000 ffff0000 ffff0000 ffff0000 ff0000ff ff0000ff 00000000",
			new GradientBevelFilter(distance, 45, bevel, [1, 0, 0.5], [0, 128, 255], 0, 0, 1, 1, "outer"));
		check("7f000000 ff800000 ffff0000 ff0000ff ff0000ff ff0000ff 00000000",
			new GradientBevelFilter(distance, 45, bevel, [1, 0, 0.5], [0, 128, 255], 0, 0, 1, 1, "full"));
		check("3f008100 3f008100 00000000 7f007e7e 7f007e7e 7f007e7e 00000000",
			new GradientBevelFilter(distance, 45, bevel, [1, 0, 0.5], [0, 128, 255], 0, 0, 0.5, 1, "full", true));
	}

	public function test_gradientFilterChanged()
	{
		if (TestDrawing.skip()) return;

		var filter = new GradientGlowFilter(6 * Math.sqrt(2) + 0.01, 45, [0x00FF00, 0x0000FF], [0, 1], [0, 255], 0, 0, 1, 1, "outer");
		check("00000000 ffff0000 ffff0000 ffff0000 ff0000ff ff0000ff 00000000", filter);
		filter.colors = [0x00FF00, 0xFFFF00];
		check("00000000 ffff0000 ffff0000 ffff0000 ffffff00 ffffff00 00000000", filter);
		filter.alphas = [0, 0.5];
		check("00000000 ffff0000 ffff0000 ffff0000 7fffff00 7fffff00 00000000", filter);
	}

	public function test_convolution()
	{
		if (TestDrawing.skip()) return;

		// AIR 32 gives these pixels
		check("00000000 ffff0000 ffff0000 ffff0000 00000000 00000000 00000000", new ConvolutionFilter());
		check("00000000 ff7f0000 ff7f0000 ff7f0000 00000000 00000000 00000000", new ConvolutionFilter(1, 1, [0.5]));
		// AIR draws 1 or 2 more pixels at each side of these
		check("- ffff3333 ffff3333 ffff3333", new ConvolutionFilter(3, 3, [0, 0, 0, 0, 1, 0, 0, 0, 0], 1, 51));
		check("- ff723333 ff723333 ff723333", new ConvolutionFilter(5, 5, [for (i in 0...25) i == 12 ? 0.25 : 0], 1, 51));
	}

	public function test_placesOfConvolution()
	{
		if (TestDrawing.skip()) return;

		// The square is blue from 8 to 10. Each filter moves that
		checkBlue(9, new ConvolutionFilter(3, 1, [1, 0, 0]));
		checkBlue(7, new ConvolutionFilter(3, 3, [0, 0, 0, 0, 0, 1, 0, 0, 0]));
		checkBlue(9, new ConvolutionFilter(2, 1, [1, 0]));
		checkBlue(8, new ConvolutionFilter(2, 1, [0, 1]));
		checkBlue(10, new ConvolutionFilter(5, 1, [1, 0, 0, 0, 0]));
		checkBlue(5, new ConvolutionFilter(7, 5, [for (i in 0...35) i == 20 ? 1 : 0]));
		checkBlue(9, new ConvolutionFilter(4, 1, [0, 1, 0, 0]));
	}

	public function test_displacementMap()
	{
		if (TestDrawing.skip()) return;

		// AIR 32 gives these pixels, and leaves out a part of a color now and then
		checkDisplacement("wrap", [
			"ffa02803 ffdb2804 ff162800 ff512801 ff8c2802 ffc72803 ff022800 ff3d2801",
			"ffa02402 fddb2303 ff162400 fd512301 ff8c2402 fdc72303 ff022400 fd3c2301",
			"ffa0c00f ffdbc014 ff16c002 ff51c007 ff8cc00d ffc7c012 ff02c000 ff3dc005",
			"ffa08c0a fddb8b0e ff168c01 fd518b05 ff8c8c09 fdc78b0d ff028c00 fd3c8b04"
		], 4, 3);
		checkDisplacement("clamp", [
			"ff000000 ff000000 ff160000 ff510000 ff8c0000 ffc70000 ffe00000 ffe00000",
			"ff000000 fd000000 ff160000 fd510000 ff8c0000 fdc70000 ffe00000 fde00000",
			"ff00c000 ff00c000 ff16c002 ff51c007 ff8cc00d ffc7c012 ffe0c015 ffe0c015",
			"ff00c000 fd00bf00 ff16c002 fd51bf07 ff8cc00d fdc7bf12 ffe0c015 fde0bf14"
		], 4, 3);
		checkDisplacement("ignore", [
			"ff002800 ff3b2801 ff162800 ff512801 ff8c2802 ffc72803 ffc22803 ffe02804",
			"ff007400 fd3a7403 ff167401 fd517404 ff8c7407 fdc7740b ffc2740a fde0740c",
			"ff00c000 ff3bc005 ff16c002 ff51c007 ff8cc00d ffc7c012 ffc2c012 ffe0c015",
			"ff00c000 fd3abf05 ff16c002 fd51bf07 ff8cc00d fdc7bf12 ffc2c012 fde0bf14"
		], 4, 3);
		checkDisplacement("color", [
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 fdff8000 ff411800 fd711700 ffa11800 fdd11700 ffff8000 fdff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ff16c002 ff51c007 ff8cc00d ffc7c012 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 fdff8000 ffff8000 fdff8000 ffff8000 fdff8000 ffff8000 fdff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000"
		], 1, 0);
	}

	private static function checkDisplacement(mode:String, rows:Array<String>, x:Int, y:Int, ?pos:haxe.PosInfos):Void
	{
		var map = new BitmapData(8, 4, true, 0);
		var source = new BitmapData(8, 4, true, 0);

		for (row in 0...4)
		{
			for (column in 0...8)
			{
				map.setPixel32(column, row, 0xFF000000 | ((column * 36) << 16) | ((row * 70 + 20) << 8));
				source.setPixel32(column, row, 0xFF000000 | ((column * 32) << 16) | ((row * 64) << 8) | (column * row));
			}
		}

		var bitmap = new Bitmap(source);
		bitmap.x = 4;
		bitmap.y = 3;
		bitmap.filters = [new DisplacementMapFilter(map, new Point(), 1, 2, 6, 8, cast mode, 0xFF8000, 1)];
		var container = new Sprite();
		container.addChild(bitmap);
		var bitmapData = TestDrawing.draw(container, 18, 11);

		for (i in 0...rows.length)
		{
			TestDrawing.equalPixels(rows[i], bitmapData, x, y + i, false, 3, pos);
		}

		TestDrawing.equalPixels("00000000", bitmapData, x - 1, y + 2, false, 0, pos);
		TestDrawing.equalPixels("00000000", bitmapData, x + rows[0].split(" ").length, y + 2, false, 0, pos);
	}

	public function test_severalFilters()
	{
		if (TestDrawing.skip()) return;

		// AIR 32 gives these pixels. The second shadow is as far from the first as that is from the object
		var red = "ffff0000 ffff0000 ffff0000 ffff0000 ffff0000 ffff0000 ffff0000 ffff0000";
		checkRow('00000000 $red ${StringTools.replace(red, "ff0000", "00ff00")} ${StringTools.replace(red, "ff0000", "0000ff")} 00000000',
			[new DropShadowFilter(8, 0, 0x00FF00, 1, 0, 0, 1, 1), new DropShadowFilter(8, 0, 0x0000FF, 1, 0, 0, 1, 1)], false, 11);
		// the end is left out: there AIR has one more empty pixel after a shadow, which the convolution takes in
		checkRow('00000000 $red ffaa5500 ff55aa00 ff00ff00 ff00ff00 ff00ff00 ff00ff00 ff00ff00 ff00ff00',
			[
				new DropShadowFilter(8, 0, 0x00FF00, 1, 0, 0, 1, 1),
				new ConvolutionFilter(3, 3, [for (i in 0...9) 1], 9, 0, false, true)
			], true, 10);
	}

	public function test_edgesOfConvolution()
	{
		if (TestDrawing.skip()) return;

		// AIR 32 gives these pixels. What it draws of a shape has one more pixel than the shape
		var ones = [for (i in 0...25) 1.0];
		var red = "ffff0000 ffff0000 ffff0000 ffff0000";
		checkRow('00000000 $red $red cccc0000 99990000 66660000 33320000 00000000', [new ConvolutionFilter(5, 5, ones, 25, 0, false, true)], false, 9);
		checkRow('00000000 ff3300cc ff660099 ff990066 ffcc0033 $red cccc0000 cc980033 cc660066 cc330098 cc0000cc 00000000',
			[new ConvolutionFilter(5, 5, ones, 25, 0, false, false, 0x0000FF, 1)], false, 9);
		checkRow('00000000 $red $red $red 00000000', [new ConvolutionFilter(5, 5, ones, 25, 0, false, true)], true, 9);
		checkRow('00000000 ff3300cc ff660099 ff990066 ffcc0033 $red ffcc0033 ff990066 ff660099 ff3300cc 00000000',
			[new ConvolutionFilter(5, 5, ones, 25, 0, false, false, 0x0000FF, 1)], true, 9);
	}

	// A line through a red object of 8x6 pixels at 12, 10
	private static function checkRow(expected:String, filters:Array<BitmapFilter>, isBitmap:Bool, x:Int, ?pos:haxe.PosInfos):Void
	{
		var object:DisplayObject = isBitmap ? new Bitmap(new BitmapData(8, 6, true, 0xFFFF0000)) : null;

		if (!isBitmap)
		{
			var shape = new Shape();
			shape.graphics.beginFill(0xFF0000);
			shape.graphics.drawRect(0, 0, 8, 6);
			object = shape;
		}

		object.x = 12;
		object.y = 10;
		object.filters = filters;
		var container = new Sprite();
		container.addChild(object);
		TestDrawing.equalPixels(expected, TestDrawing.draw(container, 48, 30), x, 13, false, 1.5, pos);
	}

	private static function checkBlue(first:Int, filter:BitmapFilter, ?pos:haxe.PosInfos):Void
	{
		var container = new Sprite();
		var square = createSquare(0, 0, 20, 0xFF0000);
		square.graphics.beginFill(0x0000FF);
		square.graphics.drawRect(8, 0, 2, 20);
		square.filters = [filter];
		container.addChild(square);

		var bitmapData = TestDrawing.draw(container, 40, 40);

		for (x in 4...16)
		{
			TestDrawing.equalPixels(x == first || x == first + 1 ? "ff0000ff" : "ffff0000", bitmapData, x, 10, false, 1.5, pos);
		}
	}

	private static function check(expected:String, filter:BitmapFilter, ?pos:haxe.PosInfos):Void
	{
		var container = new Sprite();
		var square = createSquare(4, 4, 10, 0xFF0000);
		square.filters = [filter];
		container.addChild(square);
		var bitmapData = TestDrawing.draw(container, 40, 40);
		var places = [3, 5, 9, 12, 16, 19, 21];
		var pixels = expected.split(" ");
		for (i in 0...pixels.length)
		{
			if (pixels[i] == "-") continue;
			TestDrawing.equalPixels(pixels[i], bitmapData, places[i], places[i], false, 1.5, pos);
		}
	}

	#if !flash
	@:access(openfl.display.DisplayObject)
	public function test_filtersOfTextField()
	{
		if (TestDrawing.skip()) return;

		function create():TextField
		{
			var textField = new TextField();
			textField.defaultTextFormat = new TextFormat("_sans", 24, 0xFFFF00);
			textField.text = "Glow";
			textField.width = 90;
			textField.height = 40;
			return textField;
		}

		// the same as with the filter on a parent, and with shaders as well
		var filters:Array<BitmapFilter> = [new GlowFilter(0x0000FF, 1, 6, 6, 4), new DropShadowFilter(4, 45, 0x000000, 0.5, 2, 2)];
		var parent = new Sprite();
		parent.addChild(create());
		parent.filters = filters;
		var expected = new Sprite();
		expected.addChild(parent);

		var textField = create();
		textField.filters = filters;
		var container = new Sprite();
		container.addChild(textField);

		var expectedPixels = TestDrawing.draw(expected, 120, 60, 0xFFFFFF);
		var pixels = TestDrawing.draw(container, 120, 60, 0xFFFFFF);
		var different = 0;
		var colored = 0;

		for (y in 0...60)
		{
			for (x in 0...120)
			{
				var pixel = pixels.getPixel(x, y);
				var expectedPixel = expectedPixels.getPixel(x, y);
				if (pixel != 0xFFFFFF) colored++;
				for (shift in [16, 8, 0])
				{
					if (Math.abs(((pixel >> shift) & 0xFF) - ((expectedPixel >> shift) & 0xFF)) > 8)
					{
						different++;
						break;
					}
				}
			}
		}

		Assert.equals(0, different);
		Assert.isTrue(colored > 500);
	}
	#end

	public function test_filtersOfButton()
	{
		if (TestDrawing.skip()) return;

		var up = createSquare(0, 0, 10, 0xFF0000);
		var button = new SimpleButton(up, up, up, up);
		button.filters = [new DropShadowFilter(6, 45, 0x0000FF, 1, 0, 0)];
		var container = new Sprite();
		container.addChild(button);

		var bitmapData = TestDrawing.draw(container, 40, 40);
		TestDrawing.equalPixels("ffff0000", bitmapData, 5, 5);
		TestDrawing.equalPixels("ff0000ff", bitmapData, 12, 12);
		TestDrawing.equalPixels("00000000", bitmapData, 16, 16);

		button.upState = createSquare(0, 0, 10, 0xFFFF00);
		bitmapData = TestDrawing.draw(container, 40, 40);
		TestDrawing.equalPixels("ffffff00", bitmapData, 5, 5);
		TestDrawing.equalPixels("ff0000ff", bitmapData, 12, 12);

		button.filters = null;
		bitmapData = TestDrawing.draw(container, 40, 40);
		TestDrawing.equalPixels("ffffff00", bitmapData, 5, 5);
		TestDrawing.equalPixels("00000000", bitmapData, 12, 12);
	}

	#if (!flash && lime)
	private static function createFilters(scale:Float):Array<BitmapFilter>
	{
		var blur = function(value:Float):Float return (value - 1) * scale + 1;
		var size = Std.int(24 * scale);
		var map = new BitmapData(size, size, false, 0x808080);
		map.fillRect(new Rectangle(0, 0, size / 2, size), 0xC08080);

		return [
			new BlurFilter(blur(8), blur(8), 1),
			new BlurFilter(blur(6), blur(3), 3),
			new GlowFilter(0xFF0000, 1, blur(8), blur(8), 1, 1),
			new GlowFilter(0xFF0000, 1, blur(8), blur(8), 1, 1, true),
			new DropShadowFilter(8 * scale, 0, 0, 1, blur(6), blur(6), 1, 1),
			new DropShadowFilter(8 * scale, 90, 0, 1, blur(6), blur(6), 1, 1, true),
			new BevelFilter(8 * scale, 0, 0xFFFFFF, 1, 0, 1, blur(6), blur(6), 1, 1),
			new GradientGlowFilter(8 * scale, 0, [0xFF0000, 0x00FF00], [0, 1], [0, 255], blur(6), blur(6), 1, 1),
			new GradientBevelFilter(8 * scale, 0, [0xFF0000, 0, 0x00FF00], [1, 0, 1], [0, 128, 255], blur(6), blur(6), 1, 1),
			new DisplacementMapFilter(map, null, 1, 2, 32 * scale, 0, DisplacementMapFilterMode.COLOR)
		];
	}

	private static function getDifference(first:BitmapData, second:BitmapData):Float
	{
		var most = 0.0;

		for (y in 0...first.height)
		{
			for (x in 0...first.width)
			{
				var pixel = first.getPixel32(x, y);
				var other = second.getPixel32(x, y);
				if (pixel == other) continue;

				for (shift in [0, 8, 16, 24])
				{
					most = Math.max(most, Math.abs(TestDrawing.getChannel(pixel, shift) - TestDrawing.getChannel(other, shift)));
				}
			}
		}

		return most;
	}

	@:access(lime.ui.Window)
	@:access(openfl.display.BitmapData)
	@:access(openfl.display.DisplayObject)
	@:access(openfl.display.OpenGLRenderer)
	public function test_pixelRatio()
	{
		if (TestDrawing.skip()) return;

		// A window that shows each point as two pixels shows what an object and filters twice as large are
		var context = Lib.current.stage.context3D;
		var window = Lib.current.stage.window;
		var scale = window.__scale;
		var draw = function(filter:BitmapFilter, size:Int, ratio:Float):BitmapData
		{
			var container = new Sprite();
			var square = createSquare(size, size, size, 0x3366CC);
			square.filters = [filter];
			container.addChild(square);
			container.__update(false, true);

			var texture = context.createRectangleTexture(144, 144, BGRA, true);
			context.setRenderToTexture(texture);
			context.clear(0, 0, 0, 0);
			context.setRenderToBackBuffer();
			var target = BitmapData.fromTexture(texture);

			var renderer = new OpenGLRenderer(context, target);
			renderer.__pixelRatio = ratio;
			renderer.__worldTransform = new Matrix(ratio, 0, 0, ratio);
			renderer.__resize(144, 144);
			window.__scale = ratio;
			target.__drawGL(container, renderer);
			window.__scale = scale;

			var result = BitmapData.fromImage(Context3DShaderRunner.readImage(context, texture, 144, 144, true));
			texture.dispose();
			return result;
		};

		var filters = createFilters(1);
		var largeFilters = createFilters(2);

		for (i in 0...filters.length)
		{
			var expected = draw(largeFilters[i], 48, 1);
			Assert.notEquals(0, expected.getPixel32(72, 72) >>> 24, "filter " + i);
			var difference = getDifference(expected, draw(filters[i], 24, 2));
			Assert.isTrue(difference <= 2, "filter " + i + ": " + difference);
		}
	}

	@:access(lime.ui.Window)
	public function test_pixelRatioOfWindow()
	{
		if (TestDrawing.skip()) return;

		// BitmapData.draw() draws the same into its pixels in every window
		var window = Lib.current.stage.window;
		var scale = window.__scale;
		var draw = function(filter:BitmapFilter, ratio:Float):BitmapData
		{
			window.__scale = ratio;
			var container = new Sprite();
			var square = createSquare(24, 24, 24, 0x3366CC);
			square.filters = [filter];
			container.addChild(square);
			var bitmapData = TestDrawing.draw(container, 72, 72);
			window.__scale = scale;
			return bitmapData;
		}

		var filters = createFilters(1);

		for (i in 0...filters.length)
		{
			var difference = getDifference(draw(filters[i], 1), draw(filters[i], 2));
			Assert.isTrue(difference <= 2, "filter " + i + ": " + difference);
		}
	}
	#end

	// The column and the row are in red and green, and the pixel in the middle is half transparent
	private static function createSource():BitmapData
	{
		var source = new BitmapData(5, 5, true, 0);
		for (i in 0...25)
		{
			source.setPixel32(i % 5, Std.int(i / 5), getColor(i % 5, Std.int(i / 5)));
		}
		return source;
	}

	private static function getColor(x:Int, y:Int):Int
	{
		return ((x == 2 && y == 2) ? 0x80000080 : 0xFF000080) | (x * 40 + 20) << 16 | (y * 40 + 20) << 8;
	}

	// Each pixel is the column and the row of one of the source, `--` for none, or `##` for one that was there before
	private static function equalPlaces(expected:Array<String>, bitmapData:BitmapData, ?pos:haxe.PosInfos):Void
	{
		for (y in 0...expected.length)
		{
			var colors = [
				for (place in expected[y].split(" ")) StringTools.hex(place == "--" ? 0 : place == "##" ? BEHIND : getColor(Std.parseInt(place.charAt(0)),
					Std.parseInt(place.charAt(1))), 8)
			];
			TestDrawing.equalPixels(colors.join(" "), bitmapData, 0, y, false, 1.5, pos);
		}
	}

	private static inline var BEHIND:Int = 0xFF00FF00;

	private static function apply(shader:Shader, sourceRect:Rectangle, destPoint:Point, extension:Int = 0):BitmapData
	{
		var target = new BitmapData(7, 7, true, BEHIND);
		var filter = new ShaderFilter(shader);
		filter.leftExtension = filter.topExtension = filter.rightExtension = filter.bottomExtension = extension;
		target.applyFilter(createSource(), sourceRect, destPoint, filter);
		return target;
	}

	// AIR filters the whole source, from the start of the target, and takes the start of the rect off the point twice
	public function test_applyFilter_shader()
	{
		if (TestDrawing.skip()) return;

		var shaders = [TestShaders.make("src")];
		#if !flash
		// With the inputs and the uniforms that OpenFL's own sources declare
		shaders.push(new openfl.display.DisplayObjectShader());
		#end

		for (shader in shaders)
		{
			equalPlaces([
				"00 10 20 30 40 ## ##",
				"01 11 21 31 41 ## ##",
				"02 12 22 32 42 ## ##",
				"03 13 23 33 43 ## ##",
				"04 14 24 34 44 ## ##",
				"## ## ## ## ## ## ##",
				"## ## ## ## ## ## ##"
			], apply(shader, new Rectangle(0, 0, 5, 5), new Point()));

			equalPlaces([
				"00 10 20 30 40 ## ##",
				"01 11 21 31 41 ## ##",
				"## ## ## ## ## ## ##",
				"## ## ## ## ## ## ##"
			], apply(shader, new Rectangle(1, 2, 3, 2), new Point(2, 1)));

			equalPlaces([
				"## ## ## ## ## ## ##",
				"## ## 21 31 41 -- --",
				"## ## 22 32 42 -- --",
				"## ## 23 33 43 -- --",
				"## ## 24 34 44 -- --",
				"## ## -- -- -- -- --",
				"## ## ## ## ## ## ##"
			], apply(shader, new Rectangle(0, 0, 5, 5), new Point(2, 1)));

			equalPlaces([
				"-- -- -- -- -- ## ##",
				"-- 00 10 20 30 ## ##",
				"-- 01 11 21 31 ## ##",
				"## ## ## ## ## ## ##"
			], apply(shader, new Rectangle(1, 1, 2, 2), new Point(1, -1), 1));
		}
	}

	public function test_applyFilter_shader_position()
	{
		if (TestDrawing.skip()) return;

		var shader = TestShaders.make("coord2");
		shader.data.front.input = createSource();

		// The position is that in the target, wherever the result starts
		var target = apply(shader, new Rectangle(0, 0, 5, 5), new Point(3, 2));
		TestDrawing.equalPixels("ff00ff00 ff00ff00 ff00ff00 ff0e0a00 ff120a00 ff160a00 ff1a0a00", target, 0, 2);
		TestDrawing.equalPixels("ff00ff00 ff00ff00 ff0e0a00 ff0e0e00 ff0e1200 ff0e1600 ff0e1a00", target, 3, 0, true);

		target = apply(shader, new Rectangle(0, 0, 5, 5), new Point(3, 2), 1);
		#if flash
		TestDrawing.equalPixels("ff00ff00 ff00ff00 ff060200 ff0a0200 ff0e0200 ff120200 ff160200", target, 0, 1);
		#else
		// GLSL counts from the first pixel that the filter adds, as on the display list
		TestDrawing.equalPixels("ff00ff00 ff00ff00 ff0a0600 ff0e0600 ff120600 ff160600 ff1a0600", target, 0, 1);
		#end
	}

	public function test_applyFilter_shader_self()
	{
		if (TestDrawing.skip()) return;

		var filter = new ShaderFilter(TestShaders.make("src"));
		filter.leftExtension = 1;
		filter.topExtension = 2;

		var bitmapData = createSource();
		bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), filter);
		equalPlaces([
			"-- -- -- -- --",
			"-- -- -- -- --",
			"-- 00 10 20 30",
			"-- 01 11 21 31",
			"-- 02 12 22 32"
		], bitmapData);

		bitmapData = createSource();
		bitmapData.applyFilter(bitmapData, new Rectangle(1, 1, 3, 3), new Point(5, 1), filter);
		equalPlaces([
			"00 10 -- -- --",
			"01 11 -- -- --",
			"02 12 10 20 30",
			"03 13 11 21 31",
			"04 14 24 34 44"
		], bitmapData);
	}

	public function test_applyFilter_shader_opaque()
	{
		if (TestDrawing.skip()) return;

		var target = new BitmapData(7, 7, false, 0xFF0000);
		target.applyFilter(createSource(), new Rectangle(0, 0, 5, 5), new Point(1, 1), new ShaderFilter(TestShaders.make("src")));
		Assert.equals(0xFF0000, target.getPixel(0, 0));
		Assert.equals(0x3C3C80, target.getPixel(1, 1));
		Assert.equals(0xFF0000, target.getPixel(6, 6));
	}

	public function test_generateFilterRect_shader()
	{
		var bitmapData = new BitmapData(20, 10);
		var filter = new ShaderFilter(TestShaders.make("src"));
		Assert.isTrue(new Rectangle(0, 0, 20, 10).equals(bitmapData.generateFilterRect(new Rectangle(3, 4, 5, 6), filter)));

		filter.leftExtension = 1;
		filter.topExtension = 2;
		filter.rightExtension = 3;
		filter.bottomExtension = 4;
		Assert.isTrue(new Rectangle(-1, -2, 24, 16).equals(bitmapData.generateFilterRect(new Rectangle(3, 4, 5, 6), filter)));
	}
}
