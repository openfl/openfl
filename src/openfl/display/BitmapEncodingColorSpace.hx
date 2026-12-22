package openfl.display;

#if !flash
/**
	The BitmapEncodingColorSpace class defines the constants that specify how
	the colors are sampled when a bitmap is compressed: the values of
	`JPEGXREncoderOptions.colorSpace`.

	A color consists of a brightness and two color differences, for which the
	eye is less sensitive, so that they can be stored for fewer pixels.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract BitmapEncodingColorSpace(String) from String to String
{
	/**
		The color differences are stored for every fourth pixel: for one of two
		in each direction.
	**/
	public var COLORSPACE_4_2_0 = "4:2:0";

	/**
		The color differences are stored for every second pixel.
	**/
	public var COLORSPACE_4_2_2 = "4:2:2";

	/**
		The color differences are stored for every pixel.
	**/
	public var COLORSPACE_4_4_4 = "4:4:4";

	/**
		The encoder chooses by the quantization.
	**/
	public var COLORSPACE_AUTO = "auto";
}
#else
typedef BitmapEncodingColorSpace = flash.display.BitmapEncodingColorSpace;
#end
