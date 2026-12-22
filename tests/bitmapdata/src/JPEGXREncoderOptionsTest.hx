package;

import openfl.display.BitmapEncodingColorSpace;
import openfl.display.JPEGXREncoderOptions;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class JPEGXREncoderOptionsTest extends Test
{
	public function test_new_()
	{
		var options = new JPEGXREncoderOptions();
		Assert.isTrue(options.quantization == 20);
		Assert.equals(BitmapEncodingColorSpace.COLORSPACE_AUTO, options.colorSpace);
		Assert.isTrue(options.trimFlexBits == 0);

		options = new JPEGXREncoderOptions(300, BitmapEncodingColorSpace.COLORSPACE_4_4_4, 99);
		Assert.isTrue(options.quantization == 300);
		Assert.equals(BitmapEncodingColorSpace.COLORSPACE_4_4_4, options.colorSpace);
		Assert.isTrue(options.trimFlexBits == 99);
	}

	public function test_values()
	{
		// anything is held
		var options = new JPEGXREncoderOptions();
		options.quantization = 0;
		options.colorSpace = cast "bogus";
		options.trimFlexBits = 15;
		Assert.isTrue(options.quantization == 0);
		Assert.equals("bogus", cast options.colorSpace);
		Assert.isTrue(options.trimFlexBits == 15);

		options.colorSpace = null;
		Assert.isNull(options.colorSpace);
	}

	public function test_colorSpaces()
	{
		Assert.equals("auto", cast BitmapEncodingColorSpace.COLORSPACE_AUTO);
		Assert.equals("4:2:0", cast BitmapEncodingColorSpace.COLORSPACE_4_2_0);
		Assert.equals("4:2:2", cast BitmapEncodingColorSpace.COLORSPACE_4_2_2);
		Assert.equals("4:4:4", cast BitmapEncodingColorSpace.COLORSPACE_4_4_4);
	}
}
