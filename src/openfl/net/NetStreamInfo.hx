package openfl.net;

#if !flash
import openfl.utils._internal.AS3Number;

/**
	The NetStreamInfo class holds what is known of a NetStream object at one
	moment, such as how fast its buffers fill.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class NetStreamInfo
{
	/**
		The size of the audio buffer in bytes.
	**/
	public var audioBufferByteLength(default, null):Float;

	/**
		The size of the audio buffer in seconds.
	**/
	public var audioBufferLength(default, null):Float;

	/**
		How many bytes came into the audio buffer.
	**/
	public var audioByteCount(default, null):Float;

	/**
		How fast the audio buffer fills, in bytes per second.
	**/
	public var audioBytesPerSecond(default, null):Float;

	/**
		The part of the audio that was lost, over RTMFP.
	**/
	public var audioLossRate(default, null):Float;

	/**
		How many bytes came into the buffer, of audio, video and data.
	**/
	public var byteCount(default, null):Float;

	/**
		How fast the buffer fills, in bytes per second.
	**/
	public var currentBytesPerSecond(default, null):Float;

	/**
		The size of the data buffer in bytes.
	**/
	public var dataBufferByteLength(default, null):Float;

	/**
		The size of the data buffer in seconds.
	**/
	public var dataBufferLength(default, null):Float;

	/**
		How many bytes of data messages came.
	**/
	public var dataByteCount(default, null):Float;

	/**
		How fast the data buffer fills, in bytes per second.
	**/
	public var dataBytesPerSecond(default, null):Float;

	/**
		How many frames of video were left out, because there was no time to
		show them.
	**/
	public var droppedFrames(default, null):Float;

	/**
		Whether the stream is a live one.
	**/
	public var isLive(default, null):Bool;

	/**
		How fast the buffer can fill at most, in bytes per second.
	**/
	public var maxBytesPerSecond(default, null):Float;

	/**
		The last metadata object of the stream, or `null`.
	**/
	public var metaData(default, null):Dynamic;

	/**
		How many bytes of the stream one second of it takes.
	**/
	public var playbackBytesPerSecond(default, null):Float;

	/**
		The name that the stream was played with, or `null`.
	**/
	public var resourceName(default, null):String;

	/**
		The smoothed round trip time to the other end of an RTMFP connection,
		in milliseconds.
	**/
	public var SRTT(default, null):Float;

	/**
		The address that the NetConnection is connected to, or `null`.
	**/
	public var uri(default, null):String;

	/**
		The size of the video buffer in bytes.
	**/
	public var videoBufferByteLength(default, null):Float;

	/**
		The size of the video buffer in seconds.
	**/
	public var videoBufferLength(default, null):Float;

	/**
		How many bytes came into the video buffer.
	**/
	public var videoByteCount(default, null):Float;

	/**
		How fast the video buffer fills, in bytes per second.
	**/
	public var videoBytesPerSecond(default, null):Float;

	/**
		The part of the video that was lost, over RTMFP.
	**/
	public var videoLossRate(default, null):Float;

	/**
		The last XMP data object of the stream, or `null`.
	**/
	public var xmpData(default, null):Dynamic;

	/**
		Creates a NetStreamInfo object, with a value for each of its
		properties.
	**/
	public function new(curBPS:Float, byteCount:Float, maxBPS:Float, audioBPS:Float, audioByteCount:Float, videoBPS:Float, videoByteCount:Float,
			dataBPS:Float, dataByteCount:Float, playbackBPS:Float, droppedFrames:Float, audioBufferByteLength:Float, videoBufferByteLength:Float,
			dataBufferByteLength:Float, audioBufferLength:Float, videoBufferLength:Float, dataBufferLength:Float, srtt:Float, audioLossRate:Float,
			videoLossRate:Float, metaData:Dynamic = null, xmpData:Dynamic = null, uri:String = null, resourceName:String = null,
			isLive:Bool = true):Void
	{
		currentBytesPerSecond = curBPS;
		this.byteCount = byteCount;
		maxBytesPerSecond = maxBPS;
		audioBytesPerSecond = audioBPS;
		this.audioByteCount = audioByteCount;
		videoBytesPerSecond = videoBPS;
		this.videoByteCount = videoByteCount;
		dataBytesPerSecond = dataBPS;
		this.dataByteCount = dataByteCount;
		playbackBytesPerSecond = playbackBPS;
		this.droppedFrames = droppedFrames;
		this.audioBufferByteLength = audioBufferByteLength;
		this.videoBufferByteLength = videoBufferByteLength;
		this.dataBufferByteLength = dataBufferByteLength;
		this.audioBufferLength = audioBufferLength;
		this.videoBufferLength = videoBufferLength;
		this.dataBufferLength = dataBufferLength;
		SRTT = srtt;
		this.audioLossRate = audioLossRate;
		this.videoLossRate = videoLossRate;
		this.metaData = metaData;
		this.xmpData = xmpData;
		this.uri = uri;
		this.resourceName = resourceName;
		this.isLive = isLive;
	}

	/**
		Lists the properties and their values as text.

		@return The text, as in `currentBytesPerSecond=1 byteCount=2 ...`.
	**/
	public function toString():String
	{
		return "currentBytesPerSecond=" + AS3Number.toString(currentBytesPerSecond)
			+ " byteCount=" + AS3Number.toString(byteCount)
			+ " maxBytesPerSecond=" + AS3Number.toString(maxBytesPerSecond)
			+ " audioBytesPerSecond=" + AS3Number.toString(audioBytesPerSecond)
			+ " audioByteCount=" + AS3Number.toString(audioByteCount)
			+ " videoBytesPerSecond=" + AS3Number.toString(videoBytesPerSecond)
			+ " videoByteCount=" + AS3Number.toString(videoByteCount)
			+ " dataBytesPerSecond=" + AS3Number.toString(dataBytesPerSecond)
			+ " dataByteCount=" + AS3Number.toString(dataByteCount)
			+ " playbackBytesPerSecond=" + AS3Number.toString(playbackBytesPerSecond)
			+ " droppedFrames=" + AS3Number.toString(droppedFrames)
			+ " audioBufferLength=" + AS3Number.toString(audioBufferLength)
			+ " videoBufferLength=" + AS3Number.toString(videoBufferLength)
			+ " dataBufferLength=" + AS3Number.toString(dataBufferLength)
			+ " audioBufferByteLength=" + AS3Number.toString(audioBufferByteLength)
			+ " videoBufferByteLength=" + AS3Number.toString(videoBufferByteLength)
			+ " dataBufferByteLength=" + AS3Number.toString(dataBufferByteLength)
			+ " srtt=" + AS3Number.toString(SRTT)
			+ " audioLossRate=" + AS3Number.toString(audioLossRate)
			+ " videoLossRate=" + AS3Number.toString(videoLossRate)
			+ " metaData=" + Std.string(metaData)
			+ " xmpData=" + Std.string(xmpData)
			+ " uri=" + Std.string(uri)
			+ " resourceName=" + Std.string(resourceName)
			+ " isLive=" + isLive;
	}
}
#else
typedef NetStreamInfo = flash.net.NetStreamInfo;
#end
