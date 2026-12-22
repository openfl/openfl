package openfl.display;

#if !flash
/**
	The JPEGXREncoderOptions class defines a compression algorithm for the
	`openfl.display.BitmapData.encode()` method.

	_OpenFL target support:_ OpenFL has no JPEG XR encoder, so the properties
	hold their values and `BitmapData.encode()` throws the ArgumentError
	#2004 of a compressor that it cannot use. PNGEncoderOptions and
	JPEGEncoderOptions work.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class JPEGXREncoderOptions
{
	/**
		How the colors are sampled, as one of the values of the
		BitmapEncodingColorSpace class.
	**/
	public var colorSpace:BitmapEncodingColorSpace;

	/**
		How much of the image is lost: 0 for nothing, and more for a smaller
		output of a lower quality, up to 100.
	**/
	public var quantization:UInt;

	/**
		How many of the least important bits of the coefficients are left out,
		from 0 to 15.
	**/
	public var trimFlexBits:UInt;

	/**
		Creates a JPEGXREncoderOptions object with the specified settings.

		@param	quantization	How much of the image is lost.
		@param	colorSpace	How the colors are sampled.
		@param	trimFlexBits	How many of the least important bits are left out.
	**/
	public function new(quantization:UInt = 20, colorSpace:BitmapEncodingColorSpace = COLORSPACE_AUTO, trimFlexBits:UInt = 0)
	{
		this.quantization = quantization;
		this.colorSpace = colorSpace;
		this.trimFlexBits = trimFlexBits;
	}
}
#else
typedef JPEGXREncoderOptions = flash.display.JPEGXREncoderOptions;
#end
