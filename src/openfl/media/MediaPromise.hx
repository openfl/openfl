package openfl.media;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.events.ErrorEvent;
import openfl.events.EventDispatcher;
#if sys
import openfl.filesystem.File;
#end
import openfl.utils.IDataInput;

/**
	The MediaPromise class stands for a picture or a video that the user took
	or chose, whose data may still have to be read. A MediaEvent object of a
	CameraUI or CameraRoll object holds it: applications do not create one.

	_OpenFL target support:_ Not currently supported, except when targeting
	AIR, as CameraRoll and CameraUI are not.

	@event close    Dispatched when the data was closed.
	@event complete Dispatched when all of the data was read.
	@event ioError  Dispatched when the data could not be read.
	@event progress Dispatched when there is more of the data.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class MediaPromise extends EventDispatcher
{
	/**
		The file that holds the picture or the video, or `null` when there is
		none.
	**/
	public var file(default, null):#if sys File #else Dynamic #end;

	/**
		Whether the data comes with time, so that `MediaPromise.open()` returns
		before it is there.
	**/
	public var isAsync(default, null):Bool = false;

	/**
		What it is: one of the values of the MediaType class.
	**/
	public var mediaType(default, null):MediaType;

	/**
		The name that a file for the data can have.
	**/
	public var relativePath(default, null):String;

	@:noCompletion private function new()
	{
		super();
	}

	/**
		Closes the data. It does nothing when it is not open.
	**/
	public function close():Void {}

	/**
		Opens the data.

		@return What the data can be read from, or `null` when there is none.
	**/
	public function open():IDataInput
	{
		return null;
	}

	/**
		Called by the runtime with an error of what reads the data.

		@param e The event of the error.
	**/
	public function reportError(e:ErrorEvent):Void {}
}
#else
#if air
typedef MediaPromise = flash.media.MediaPromise;
#end
#end
