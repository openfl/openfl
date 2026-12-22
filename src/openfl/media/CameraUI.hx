package openfl.media;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.errors.ArgumentError;
import openfl.events.EventDispatcher;
import openfl.permissions.PermissionStatus;

/**
	The CameraUI class opens the camera application of a phone or tablet for
	the user to take a picture or a video. Use the Camera class to capture
	video in the application itself.

	Ask `CameraUI.isSupported` before using it.

	_OpenFL target support:_ Not currently supported, except when targeting
	AIR: `CameraUI.isSupported` is `false`, and the methods do nothing, as in
	AIR on the desktop.

	@event cancel   Dispatched when the user closed the camera application
					without taking a picture or a video.
	@event complete Dispatched when the user took one, with a MediaPromise
					object for it.
	@event error    Dispatched when the camera application could not be
					opened.

	@see `openfl.media.Camera`
	@see `openfl.media.CameraRoll`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class CameraUI extends EventDispatcher
{
	/**
		Whether the platform has a camera application to open.
	**/
	public static var isSupported(default, never):Bool = false;

	/**
		Whether the user allowed the application to open it.
	**/
	public static var permissionStatus(get, never):PermissionStatus;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(CameraUI, "permissionStatus", {get: function() return CameraUI.get_permissionStatus()});
	}
	#end

	/**
		Creates a CameraUI object.
	**/
	public function new()
	{
		super();
	}

	/**
		Opens the camera application. A `complete` event brings what the user
		took.

		@param requestedMediaType What to take: one of the values of the
								  MediaType class.
		@throws ArgumentError The value is none of them.
	**/
	public function launch(requestedMediaType:MediaType):Void
	{
		if (requestedMediaType != MediaType.IMAGE && requestedMediaType != MediaType.VIDEO)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}
	}

	/**
		Asks the user to allow the camera application. A `permissionStatus`
		event brings the answer.
	**/
	public function requestPermission():Void {}

	// Get & Set Methods
	@:noCompletion private static function get_permissionStatus():PermissionStatus
	{
		return PermissionStatus.DENIED;
	}
}
#else
#if air
typedef CameraUI = flash.media.CameraUI;
#end
#end
