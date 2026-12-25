package openfl.net;

#if !flash
#if desktop
import haxe.io.Path;
import openfl.events.Event;
import openfl.events.EventDispatcher;
#if lime
import lime.ui.FileDialog;
#end
#if sys
import sys.FileSystem;
#end
/**
	The FileReferenceList class provides a means to let users select one or
	more files for uploading. A FileReferenceList object represents a group of
	one or more local files on the user's disk as an array of FileReference
	objects. For detailed information and important considerations about
	FileReference objects and the FileReference class, which you use with
	FileReferenceList, see the FileReference class.
	To work with the FileReferenceList class:

	* Instantiate the class: `var myFileRef = new FileReferenceList();`
	* Call the `FileReferenceList.browse()` method, which opens a dialog box
	that lets the user select one or more files for upload:
	`myFileRef.browse();`
	* After the `browse()` method is called successfully, the `fileList`
	property of the FileReferenceList object is populated with an array of
	FileReference objects.
	* Call `FileReference.upload()` on each element in the `fileList` array.

	The FileReferenceList class includes a `browse()` method and a `fileList`
	property for working with multiple files. While a call to
	`FileReferenceList.browse()` is executing, SWF file playback pauses in
	stand-alone and external versions of Flash Player and in AIR for Linux and
	Mac OS X 10.1 and earlier.

	@event cancel Dispatched when the user dismisses the file-browsing dialog
				  box. (This dialog box opens when you call the
				  `FileReferenceList.browse()`, `FileReference.browse()`, or
				  `FileReference.download()` methods.)
	@event select Dispatched when the user selects one or more files to upload
				  from the file-browsing dialog box. (This dialog box opens
				  when you call the `FileReferenceList.browse()`,
				  `FileReference.browse()`, or `FileReference.download()`
				  methods.) When the user selects a file and confirms the
				  operation (for example, by clicking Save), the
				  `FileReferenceList` object is populated with FileReference
				  objects that represent the files that the user selects.

	@see [Using the FileReferenceList class](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/using-the-filereference-class.html#filereferencelist-class)
	@see `openfl.net.FileReference`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.net.FileReference)
class FileReferenceList extends EventDispatcher
{
	/**
		An array of `FileReference` objects.
		When the `FileReferenceList.browse()` method is called and the user
		has selected one or more files from the dialog box that the `browse()`
		method opens, this property is populated with an array of
		FileReference objects, each of which represents the files the user
		selected. You can then use this array to upload each file with the
		`FileReference.upload()`method. You must upload one file at a time.

		The `fileList` property is populated anew each time browse() is called
		on that FileReferenceList object.

		The properties of `FileReference` objects are described in the
		FileReference class documentation.
	**/
	public var fileList(default, null):Array<FileReference>;

	/**
		Creates a new FileReferenceList object. A FileReferenceList object
		contains nothing until you call the `browse()` method on it and the
		user selects one or more files. When you call `browse()` on the
		FileReference object, the `fileList` property of the object is
		populated with an array of `FileReference` objects.
	**/
	public function new()
	{
		super();
	}

	/**
		Displays a file-browsing dialog box that lets the user select one or
		more local files to upload. The dialog box is native to the user's
		operating system.
		In Flash Player 10 and later, you can call this method successfully
		only in response to a user event (for example, in an event handler for
		a mouse click or keypress event). Otherwise, calling this method
		results in Flash Player throwing an Error.

		When you call this method and the user successfully selects files, the
		`fileList` property of this FileReferenceList object is populated with
		an array of FileReference objects, one for each file that the user
		selects. Each subsequent time that the FileReferenceList.browse()
		method is called, the `FileReferenceList.fileList` property is reset
		to the file(s) that the user selects in the dialog box.

		Using the `typeFilter` parameter, you can determine which files the
		dialog box displays.

		Only one `FileReference.browse()`, `FileReference.download()`, or
		`FileReferenceList.browse()` session can be performed at a time on a
		FileReferenceList object (because only one dialog box can be opened at
		a time).

		@return Returns `true` if the parameters are valid and the
				file-browsing dialog box opens.
		@throws ArgumentError         If the `typeFilter` array does not
									  contain correctly formatted FileFilter
									  objects, an exception is thrown. For
									  details on correct filter formatting,
									  see the FileFilter documentation.
		@throws Error                 If the method is not called in response
									  to a user action, such as a mouse event
									  or keypress event.
		@throws IllegalOperationError Thrown for the following reasons: 1)
									  Another FileReference or
									  FileReferenceList browse session is in
									  progress; only one file browsing session
									  may be performed at a time. 2) A setting
									  in the user's mms.cfg file prohibits
									  this operation.
		@event cancel Invoked when the user dismisses the dialog box by
					  clicking Cancel or by closing it.
		@event select Invoked when the user has successfully selected an item
					  for upload from the dialog box.
	**/
	public function browse(typeFilter:Array<FileFilter> = null):Bool
	{
		#if desktop
		var filter:String = null;

		if (typeFilter != null)
		{
			var filters:Array<String> = [];

			for (type in typeFilter)
			{
				filters.push(StringTools.replace(StringTools.replace(type.extension, "*.", ""), ";", ","));
			}

			filter = filters.join(";");
		}

		fileList = new Array();

		#if (lime && !macro)
		var fileDialog = new FileDialog();
		fileDialog.onCancel.add(fileDialog_onCancel);
		fileDialog.onSelectMultiple.add(fileDialog_onSelectMultiple);
		fileDialog.browse(OPEN_MULTIPLE, filter);
		return true;
		#end
		#end

		return false;
	}

	// Event Handlers
	@:noCompletion private function fileDialog_onCancel():Void
	{
		#if openfl_pool_events
		var cancelEvent = Event.__pool.get();
		cancelEvent.type = Event.CANCEL;
		#else
		var cancelEvent = new Event(Event.CANCEL);
		#end

		dispatchEvent(cancelEvent);

		#if openfl_pool_events
		Event.__pool.release(cancelEvent);
		#end
	}

	@:noCompletion private function fileDialog_onSelectMultiple(paths:Array<String>):Void
	{
		for (path in paths)
		{
			var fileReference = new FileReference();

			#if sys
			var fileInfo = FileSystem.stat(path);
			fileReference.creationDate = fileInfo.ctime;
			fileReference.modificationDate = fileInfo.mtime;
			fileReference.size = fileInfo.size;
			fileReference.type = "." + Path.extension(path);
			#end

			fileReference.__path = path;
			fileReference.name = Path.withoutDirectory(path);

			fileList.push(fileReference);
		}

		#if openfl_pool_events
		var selectEvent = Event.__pool.get();
		selectEvent.type = Event.SELECT;
		#else
		var selectEvent = new Event(Event.SELECT);
		#end

		dispatchEvent(selectEvent);

		#if openfl_pool_events
		Event.__pool.release(selectEvent);
		#end
	}
}
#elseif js
import openfl.utils.ByteArray;
import openfl.events.MouseEvent;
import openfl.net.FileFilter;
import openfl.net.FileReference;
import openfl.events.EventDispatcher;
import openfl.events.Event;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.events.Event)
@:access(openfl.net.FileReference)
class FileReferenceList extends EventDispatcher
{
	public var fileList(default, null):Array<FileReference>;

	private var fileInput:Dynamic;

	public function new()
	{
		super();
		fileList = new Array<FileReference>();
	}

	public function browse(typeFilter:Array<FileFilter> = null):Bool
	{
		fileInput = js.Browser.document.createElement("input");
		fileInput.type = "file";
		fileInput.multiple = true;
		var accept = FileReference.__getAcceptFilter(typeFilter);
		if (accept != null)
		{
			fileInput.accept = accept;
		}
		fileInput.addEventListener("change", fileInput_onChange);
		fileInput.click();
		return true;
	}

	private function fileInput_onChange(event:Dynamic):Void
	{
		var files = (event.target : js.html.InputElement).files;
		if (files.length == 0)
		{
			#if openfl_pool_events
			var cancelEvent = Event.__pool.get();
			cancelEvent.type = Event.CANCEL;
			#else
			var cancelEvent = new Event(Event.CANCEL);
			#end

			dispatchEvent(cancelEvent);

			#if openfl_pool_events
			Event.__pool.release(cancelEvent);
			#end
			return;
		}

		// every choice of files is a list of its own
		var selected = new Array<FileReference>();
		var pending = files.length;
		for (i in 0...files.length)
		{
			var fileReference = new FileReference();
			fileReference.__setFile(files[i]);
			selected.push(fileReference);

			var reader = new js.html.FileReader();
			reader.addEventListener("load", function(readerEvent)
			{
				fileReference.data = ByteArray.fromArrayBuffer(readerEvent.target.result);
			});
			// also after an error: a file that cannot be read then gives the error in load()
			reader.addEventListener("loadend", function(_)
			{
				pending--;
				if (pending > 0) return;

				fileList = selected;

				#if openfl_pool_events
				var selectEvent = Event.__pool.get();
				selectEvent.type = Event.SELECT;
				#else
				var selectEvent = new Event(Event.SELECT);
				#end

				dispatchEvent(selectEvent);

				#if openfl_pool_events
				Event.__pool.release(selectEvent);
				#end
			});
			reader.readAsArrayBuffer(cast files[i]);
		}
	}
}
#end
#else
typedef FileReferenceList = flash.net.FileReferenceList;
#end
