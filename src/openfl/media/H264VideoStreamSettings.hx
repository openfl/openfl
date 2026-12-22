package openfl.media;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;

/**
	The H264VideoStreamSettings class holds how the video of a stream that
	publishes to Flash Media Server is compressed with H.264.

	OpenFL publishes to no server, so it checks and keeps the values and does
	nothing with them.

	@see `openfl.net.NetStream.videoStreamSettings`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class H264VideoStreamSettings extends VideoStreamSettings
{
	@:noCompletion private static var __levels:Array<String> = [
		"1", "1b", "1.1", "1.2", "1.3", "2", "2.1", "2.2", "3", "3.1", "3.2", "4", "4.1", "4.2", "5", "5.1"
	];

	/**
		The H.264 level, one of the values of the H264Level class. The default
		value is `H264Level.LEVEL_2_1`.
	**/
	public var level(default, null):String = H264Level.LEVEL_2_1;

	/**
		The H.264 profile, one of the values of the H264Profile class. The default
		value is `H264Profile.BASELINE`.
	**/
	public var profile(default, null):String = H264Profile.BASELINE;

	/**
		Creates settings for H.264 video that leave its size to the camera.
	**/
	public function new()
	{
		super();
		codec = VideoCodec.H264AVC;
	}

	/**
		Sets the profile and the level of the video. Both are kept as they are
		written, and may be in capitals.

		@param profile One of the values of the H264Profile class.
		@param level   One of the values of the H264Level class.

		@throws ArgumentError `profile` or `level` is none of these values.
		@throws TypeError     `profile` or `level` is `null`.
	**/
	public function setProfileLevel(profile:String, level:String):Void
	{
		if (profile == null || level == null)
		{
			throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		}

		var name = profile.toLowerCase();
		if (name != "baseline" && name != "main") throw new ArgumentError("Error #2008: Parameter profile must be one of the accepted values.", 2008);
		if (__levels.indexOf(level.toLowerCase()) == -1) throw new ArgumentError("Error #2008: Parameter level must be one of the accepted values.", 2008);

		this.profile = profile;
		this.level = level;
	}
}
#else
typedef H264VideoStreamSettings = flash.media.H264VideoStreamSettings;
#end
