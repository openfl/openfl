package openfl.desktop;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.events.ErrorEvent;
import openfl.utils.IDataInput;

/**
	The IFilePromise interface defines the methods and properties required to
	create an object that serves the contents of a file promise.

	A file promise is a stand-in for a file that does not exist yet. An
	application puts an array of objects that implement IFilePromise on a
	Clipboard object with `ClipboardFormats.FILE_PROMISE_LIST_FORMAT`, and the
	file is only made, from the data the object gives, once the user has dropped
	it somewhere.

	When the data of a promise is asked for, `open()` is called, which returns
	the data to read, then `close()`. Where the data is not available at once,
	`isAsync` is `true`, and the object `open()` returned dispatches progress and
	complete events as the data comes. Problems on the way are given to
	`reportError()`.

	`Loader.loadFilePromise()` loads the data of a file promise too, on every
	target.

	_OpenFL target support:_ File promises cannot be dropped or pasted, except
	when targeting AIR. `Clipboard.supportsFilePromise` tells whether they can.
**/
interface IFilePromise
{
	/**
		Whether the object that `open()` returns gives its data over time, and
		dispatches events as it does, rather than all at once.
	**/
	public var isAsync(get, never):Bool;

	/**
		The path and file name of the file to make, relative to where the
		promise is dropped.

		The path can name folders, which are made as well, but it must not
		leave the folder of the drop.
	**/
	public var relativePath(get, never):String;

	/**
		Called once the data of the promise has been read, or could not be, so
		that the object can release what it holds.
	**/
	public function close():Void;

	/**
		Called when the data of the promise is needed.

		@return The object to read the file's contents from.
	**/
	public function open():IDataInput;

	/**
		Called when the file could not be made, or its data not be read.

		@param e The event that tells what went wrong.
	**/
	public function reportError(e:ErrorEvent):Void;
}
#else
#if air
typedef IFilePromise = flash.desktop.IFilePromise;
#end
#end
