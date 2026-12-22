package openfl.media;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.display.BitmapData;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.permissions.PermissionStatus;

/**
	The CameraRoll class lets an application add pictures to the pictures of a
	phone or tablet, and lets the user choose one of them.

	Ask `CameraRoll.supportsAddBitmapData` and
	`CameraRoll.supportsBrowseForImage` before using it.

	_OpenFL target support:_ Not currently supported, except when targeting
	AIR: both are `false`, and the methods do nothing, as in AIR on the
	desktop.

	@event cancel   Dispatched when the user closed the pictures without
					choosing one.
	@event complete Dispatched when `CameraRoll.addBitmapData()` added the
					picture.
	@event error    Dispatched when a picture could not be added or read.
	@event select   Dispatched when the user chose a picture, with a
					MediaPromise object for it.

	@see `openfl.media.CameraUI`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class CameraRoll extends EventDispatcher
{
	/**
		Whether the user allowed the application to use the pictures.
	**/
	public static var permissionStatus(get, never):PermissionStatus;

	/**
		Whether `CameraRoll.addBitmapData()` works on this platform.
	**/
	public static var supportsAddBitmapData(default, never):Bool = false;

	/**
		Whether `CameraRoll.browseForImage()` works on this platform.
	**/
	public static var supportsBrowseForImage(default, never):Bool = false;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(CameraRoll, "permissionStatus", {get: function() return CameraRoll.get_permissionStatus()});
	}
	#end

	/**
		Creates a CameraRoll object.
	**/
	public function new()
	{
		super();
	}

	/**
		Adds a picture to the pictures of the device. A `complete` event says
		that it is there.

		@param bitmapData The picture.
		@throws TypeError The picture is `null`.
	**/
	public function addBitmapData(bitmapData:BitmapData):Void
	{
		if (bitmapData == null)
		{
			throw new TypeError("Error #2007: Parameter bitmapData must be non-null.", 2007);
		}
	}

	/**
		Shows the pictures of the device for the user to choose one. A `select`
		event brings the picture.

		@param value How large and where to show them.
	**/
	public function browseForImage(value:CameraRollBrowseOptions = null):Void {}

	/**
		Asks the user to allow the pictures. A `permissionStatus` event brings
		the answer.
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
typedef CameraRoll = flash.media.CameraRoll;
#end
#end
