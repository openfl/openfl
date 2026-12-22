package openfl.media;

#if !flash
/**
	The VideoStreamSettings class holds how the video of a stream that
	publishes to Flash Media Server is compressed: its codec, size, frame rate
	and bandwidth. A value of -1, which all have at first, leaves the choice to
	the camera.

	OpenFL publishes to no server, so it checks and keeps the values and does
	nothing with them.

	@see `openfl.net.NetStream.videoStreamSettings`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class VideoStreamSettings
{
	/**
		The most bandwidth that the video may take, in bytes per second, 0 when
		only the quality matters, or -1.
	**/
	public var bandwidth(default, null):Int = -1;

	/**
		The codec that compresses the video, `VideoCodec.SORENSON`.
	**/
	public var codec(default, null):String = VideoCodec.SORENSON;

	/**
		The number of frames per second, at most 60, or -1.
	**/
	public var fps(default, null):Float = -1;

	/**
		The height of the picture in pixels, from 1 to 1920, or -1.
	**/
	public var height(default, null):Int = -1;

	/**
		One of how many frames is a key frame, from 1 to 300, or -1.
	**/
	public var keyFrameInterval(default, null):Int = -1;

	/**
		The quality of the picture, from 0, for which the bandwidth decides, to
		100, which loses nothing, or -1.
	**/
	public var quality(default, null):Int = -1;

	/**
		The width of the picture in pixels, from 1 to 1920, or -1.
	**/
	public var width(default, null):Int = -1;

	/**
		Creates settings that leave all to the camera.
	**/
	public function new() {}

	/**
		Sets one of how many frames is transmitted in full. The others only have
		what changed.

		@param keyFrameInterval A number from 1 to 300, or -1. Any other number
								becomes the nearest of these.
	**/
	public function setKeyFrameInterval(keyFrameInterval:Int):Void
	{
		this.keyFrameInterval = __limit(keyFrameInterval, 1, 300);
	}

	/**
		Sets the size and the frame rate of the video. A number outside of what is
		possible becomes the nearest that is.

		@param width  The width in pixels, from 1 to 1920, or -1.
		@param height The height in pixels, from 1 to 1920, or -1.
		@param fps    The number of frames per second, from 0 to 60, or -1.
	**/
	public function setMode(width:Int, height:Int, fps:Float):Void
	{
		this.width = __limit(width, 1, 1920);
		this.height = __limit(height, 1, 1920);
		// No number becomes 0 as well
		this.fps = fps == -1 ? -1 : fps > 60 ? 60 : fps > 0 ? fps : 0;
	}

	/**
		Sets how much bandwidth the video may take, or how good it has to be.

		@param bandwidth The bytes per second, 0 to use what the quality needs,
						 or -1.
		@param quality   The quality from 0 to 100, where 0 uses what the
						 bandwidth allows, or -1.
	**/
	public function setQuality(bandwidth:Int, quality:Int):Void
	{
		this.bandwidth = bandwidth < -1 ? 0 : bandwidth;
		this.quality = __limit(quality, 0, 100);
	}

	@:noCompletion private static function __limit(value:Int, min:Int, max:Int):Int
	{
		return value == -1 ? -1 : value < min ? min : value > max ? max : value;
	}
}
#else
typedef VideoStreamSettings = flash.media.VideoStreamSettings;
#end
