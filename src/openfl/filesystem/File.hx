package openfl.filesystem;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import haxe.io.Bytes;
import haxe.io.Eof;
import haxe.io.Path;
import lime.system.System;
import openfl.desktop.Icon;
import openfl.errors.IllegalOperationError;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.FileFilter;
import openfl.events.FileListEvent;
import openfl.net.FileReference;
import openfl.permissions.PermissionStatus;
import openfl.utils.ByteArray;
import openfl.utils._internal.CharacterSet;
import sys.FileSystem;
import sys.io.Process;
#if (lime && !macro)
import lime.ui.FileDialog;
#end
import lime.system.BackgroundWorker;

@:noCompletion private typedef HaxeFile = sys.io.File;

/**
	A File object represents a path to a file or directory. This can be an existing file
	or directory, or it can be one that does not yet exist; for instance, it can represent
	the path to a file or directory that you plan to create.

	The File class has a number of properties and methods for getting information about the
	file system and for performing operations, such as copying files and directories.

	You can use File objects along with the FileStream class to read and write files.

	The File class extends the FileReference class. The FileReference class represents a
	pointer to a file, but the File class adds properties and methods that are not exposed
	in Flash or HTML5.

	The File class includes static properties that let you reference commonly used directory
	locations. These static properties include:

	* File.applicationStorageDirectory—a storage directory unique to each installed	application
	* File.applicationDirectory—the read-only directory where the application is installed
	(along with any installed assets)
	* File.desktopDirectory—the user's desktop directory
	* File.documentsDirectory—the user's documents directory
	* File.userDirectory—the user directory

	These properties have meaningful values on different operating systems. For example,
	Mac OS, Linux, and Windows each have different native paths to the user's desktop directory.
	However, the File.desktopDirectory property points to the correct desktop directory path
	on each of these platforms. To write applications that work well across platforms, use these
	properties as the basis for referencing other files used by the application. Then use the
	resolvePath() method to refine the path. For example, this code points to the preferences.xml
	file in the application storage directory:

	```haxe
	var prefsFile:File = File.applicationStorageDirectory;
	prefsFile = prefsFile.resolvePath("preferences.xml");
	```

	If you use a literal native path in referencing a file, it will only work on one platform.
	For example, the following File object would only work on Windows:

	```haxe
	new File("C:\Documents and Settings\joe\My Documents\test.txt")
	```

	The application storage directory is particularly useful. It gives an application-specific
	storage directory for the OpenFL application. It is defined by the File.applicationStorageDirectory
	property.

	@see [Related: FileStream](https://api.openfl.org/openfl/filesystem/FileStream.html)

	@event cancel    			Dispatched when a pending asynchronous operation is canceled.
	@event complete  			Dispatched when an asynchronous operation is complete.
	@event directoryListing 	Dispatched when a directory list is available as a result of a
	call to the getDirectoryListingAsync() method.
	@event ioError  			Dispatched when an error occurs during an asynchronous file operation.
	@event securityError  		Dispatched when an operation violates a security constraint.
	@event select    			Dispatched when the user selects a file or directory from a file-
	or directory-browsing dialog box.
	@event selectMultiple  		Dispatched when the user selects files from the dialog box opened
	by a call to the browseForOpenMultiple() method.

	@see [Using the native file system API](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/using-the-native-file-system-api.html)
	@see [Native file system basics](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/native-file-system-basics.html)
	@see [Working with File objects in OpenFL](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-file-objects-in-openfl.html)
	@see [Getting file system information](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/getting-file-system-information.html)
	@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	@see `openfl.filesystem.FileStream`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.events.Event)
class File extends FileReference
{
	/**
		The folder containing the application's installed files.

		The url* property for this object uses the app URL scheme (not the file URL scheme). This
		means that the url string is specified starting with "app:" (not "file:"). Also, if you
		create a File object relative to the File.applicationDirectory directory (by using the
		resolvePath() method), the url property of the File object also uses the app URL scheme.
		*The url property is currently unsupported on all targets execpt AIR.

		Note: You cannot write to files or directories that have paths that use the app: URL scheme.
		Also, you cannot delete or create files or folders that have paths that use the app: URL
		scheme. Modifying content in the application directory is a bad practice, for security
		reasons, and is blocked by the operating system on some platforms. If you want to store
		application-specific data, consider using the application storage directory
		(File.applicationStorageDirectory). If you want any of the content in the application
		storage directory to have access to the application-privileged functionality (AIR APIs),
		you can expose that functionality by using a sandbox bridge.

		The applicationDirectory property provides a way to reference the application directory
		that works across platforms. If you set a File object to reference the application
		directory using the nativePath or url property, it will only work on the platform for
		which that path is valid.

		On Android, the nativePath property of a File object pointing to the application directory
		is an empty string. Use the url property to access application files.

		@see [Working with File objects in OpenFL](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-file-objects-in-openfl.html)
	**/
	public static var applicationDirectory(get, never):File;

	/**
		The application's private storage directory.

		Each application has a unique, persistent application storage directory, which is
		created when you first access File.applicationStorageDirectory. This directory is unique
		to each application and user. This directory is a convenient location to store user-specific
		or application-specific data.

		The url property* for this object uses the app-storage URL scheme (not the file URL scheme).
		This means that the url string is specified starting with "app-storage:" (not "file:").
		Also, if you create a File object relative to the File.applicationStoreDirectory directory
		(by using the resolvePath() method), the url of the File object also uses the app-storage
		URL scheme (as in the example).
		*The url property is currently unsupported on all targets execpt AIR.

		The applicationStorageDirectory property provides a way to reference the application
		storage directory that works across platforms. If you set a File object to reference the
		application storage directory using the nativePath or url property, it will only work on
		the platform for which that path is valid.

		The following code creates a File object pointing to the "images" subdirectory of the application storage directory.

		```haxe
		import openfl.filesystem.File;

		var tempFiles:File = File.applicationStorageDirectory;
		tempFiles = tempFiles.resolvePath("images/");
		trace(tempFiles.url); // app-storage:/images
		```

		@see [Working with File objects in OpenFL](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-file-objects-in-openfl.html)
	**/
	public static var applicationStorageDirectory(get, never):File;

	/**
		The application's cache directory, for files that the application can
		make again. The system may delete them when it needs the space.

		_OpenFL target support:_ With Lime 8.4.0 or later the directory is the
		application's own, on every system. With older versions, and in AIR on
		Windows, it is the directory for temporary files.
	**/
	public static var cacheDirectory(get, never):File;

	/**
		The user's desktop directory.

		The desktopDirectory property provides a way to reference the desktop directory that works across platforms. If you
		set a File object to reference the desktop directory using the nativePath or url property, it will only work on the
		platform for which that path is valid.

		If an operating system does not support a desktop directory, a suitable directory in the file system is used instead.

		The following code outputs a list of files and directories contained in the user's desktop directory.

		```haxe
		import openfl.filesystem.File;
		var desktop:File = File.desktopDirectory;

		var files:Array = desktop.getDirectoryListing();

		for (i in 0...files.length) {
			trace(files[i].nativePath);
		}
		```

		@see [Working with File objects in OpenFL](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-file-objects-in-openfl.html)
	**/
	public static var desktopDirectory(get, never):File;

	/**
		The user's documents directory.

		On Windows, this is the My Documents directory (for example, C:\Documents and Settings\userName\My
		Documents). On Mac OS, the default location is /Users/userName/Documents. On Linux, the default location
		is /home/userName/Documents (on an English system), and the property observes the xdg-user-dirs setting.

		The documentsDirectory property provides a way to reference the documents directory that works across
		platforms. If you set a File object to reference the documents directory using the nativePath or url
		property, it will only work on the platform for which that path is valid.

		If an operating system does not support a documents directory, a suitable directory in the file system
		is used instead.

		The following code uses the File.documentsDirectory property and the File.createDirectory() method to
		ensure that a directory named "OpenFL Test" exists in the user's documents directory.

		```haxe
		import openfl.filesystem.File;

		var directory:File = File.documentsDirectory;
		directory = directory.resolvePath("OpenFL Test");

		File.createDirectory(directory);
		trace(directory.exists); // true
		```

		@see [Working with File objects in OpenFL](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-file-objects-in-openfl.html)
	**/
	public static var documentsDirectory(get, never):File;

	/**
		The application's working directory.
	**/
	public static var workingDirectory(get, never):File;

	/**
		Indicates whether the file was downloaded, from the internet or another
		place that the system does not trust. Set the property to mark a file so,
		or to take the mark off it.

		Windows and macOS have such marks. Elsewhere, and for directories and files
		that do not exist, the property is `false`, and setting it does nothing.

		@throws IllegalOperationError The object has no path (#2037).
	**/
	public var downloaded(get, set):Bool;

	/**
		Indicates whether the referenced file or directory exists.  The value is true if the File object points
		to an existing file or directory, false otherwise.

		The following code creates a temporary file, then deletes it and uses the File.exists property to check
		for the existence of the file.

		```haxe
		import openfl.filesystem.*;

		var temp:File = File.createTempFile();
		trace(temp.exists); // true
		temp.deleteFile();
		trace(temp.exists); // false
		```
	**/
	public var exists(get, never):Bool;

	/**
		An Icon object containing the icons defined for the file. An Icon object
		is an array of BitmapData objects corresponding to the various icon
		states. On Linux, the Icon object contains no icons. On Android, the
		`icon` property is `null`.
	**/
	public var icon(default, never):Icon = null;

	/**
		Indicates whether the reference is to a directory.  The value is true if the File object points to a directory; false otherwise.

		The following code creates an array of File objects pointing to files and directories in the user directory and then uses the
		isDirectory property to list only those File objects that point to directories (not to files).

		```haxe
		import openfl.filesystem.*;

		var userDirFiles:Array = File.userDirectory.getDirectoryListing();
		for (i in 0...userDirFiles.length) {
			if (userDirFiles[i].isDirectory) {
				trace(userDirFiles[i].nativePath);
			}
		}
		```

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public var isDirectory(get, never):Bool;

	/**
		Indicates whether the referenced file or directory is "hidden." The value is true if the
		referenced file or directory is hidden, false otherwise.

		The following code creates an array of File objects pointing to files and directories in
		the user directory and then uses the isHidden property to list hidden files and directories.

		```haxe
		import openfl.filesystem.*;

		var userDirFiles:Array = File.userDirectory.getDirectoryListing();
		for (i in 0...userDirFiles.length) {
			if (userDirFiles[i].isHidden) {
				trace(userDirFiles[i].nativePath);
			}
		}
		```
	**/
	public var isHidden(get, never):Bool;

	/**
		Indicates whether the reference is to a package: a directory that macOS
		shows to the user as one file, such as an application. On other systems it
		is always `false`.

		@throws IllegalOperationError The object has no path (#2037).
	**/
	public var isPackage(get, never):Bool;

	/**
		Indicates whether the reference is to a symbolic link. On Windows,
		junctions count too.

		_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0
		or later, and is `false` with older versions.

		@throws IllegalOperationError The object has no path (#2037).
	**/
	public var isSymbolicLink(get, never):Bool;

	/**
		The line-ending character sequence used by the host operating system.

		On Mac OS and Linux, this is the line-feed character (character code
		`0x0A` hexadecimal). On Windows, this is the carriage return character
		(character code `0x0D` hexadecimal) followed by the line-feed character
		(character code `0x0A` hexadecimal).

		@see [Getting file system information](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/getting-file-system-information.html)
	**/
	public static var lineEnding(get, never):String;

	/**
		The full path in the host operating system representation. On Mac OS and Linux, the forward
		slash (/) character is used as the path separator. However, in Windows, you can set the nativePath
		property by using the forward slash character or the backslash (\) character as the path separator,
		and AIR automatically replaces forward slashes with the appropriate backslash character.

		Before writing code to set the nativePath property directly, consider whether doing so may result
		in platform-specific code. For example, a native path such as "C:\\Documents and Settings\\bob\\Desktop"
		is only valid on Windows. It is far better to use the following static properties, which represent
		commonly used directories, and which are valid on all platforms:

			*File.applicationDirectory
			*File.applicationStorageDirectory
			*File.desktopDirectory
			*File.documentsDirectory
			*File.userDirectory

		You can use the resolvePath() method to get a path relative to these directories.

		@throws ArgumentError The syntax of the path is invalid.
		@throws SecurityError The caller is not in the application security sandbox.

		The following code shows the difference between the nativePath property and the url property of a File object.
		The comments show results on an example Windows computer.

		```haxe
		import openfl.filesystem.File;

		var docs:File = File.documentsDirectory;
		trace(docs.nativePath); // C:\Documents and Settings\turing\My Documents
		trace(docs.url); // file:///C:/Documents%20and%20Settings/turing/My%20Documents
		```
	**/
	public var nativePath(get, set):String;

	/**
		The directory that contains the file or directory referenced by this File object.

		If the file or directory does not exist, the parent property still returns the File object that points to the
		containing directory, even if that directory does not exist.

		This property is identical to the return value for resolvePath("..") except that the parent of a root directory
		is null.

		The following code uses the parent property to show the directory that contains a temporary file.

		```haxe
		import openfl.filesystem.File;

		var tempFile:File = File.createTempDirectory();
		trace(tempFile.parent.nativePath);
		tempFile.deleteFile();
		```

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public var parent(get, never):File;

	/**
		Whether the application may use the user's files. Only mobile systems
		ask the user, so on a desktop this is always `PermissionStatus.GRANTED`.

		_OpenFL target support:_ When not targeting AIR, this is `GRANTED` on
		every system.
	**/
	public static var permissionStatus(get, never):PermissionStatus;

	/**
		Specifies whether the operating system leaves the file out of its backups.
		Only iOS has such a mark.

		_OpenFL target support:_ When not targeting AIR, the property is always
		`false`, and setting it does nothing, as in AIR on a desktop.
	**/
	public var preventBackup(get, set):Bool;

	/**
		The host operating system's path component separator character.

		On Mac OS and Linux, this is the forward slash (`/`) character. On
		Windows, it is the backslash (`\`) character.

		Note: When using the backslash character in a String literal, remember
		to type the character twice (as in `"directory\\file.ext"`). Each pair
		of backslashes in a String literal represent a single backslash in the
		String.

		@see [Getting file system information](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/getting-file-system-information.html)
	**/
	public static var separator(get, never):String;

	/**
		The space, in bytes, that the user can still use on the volume that holds
		the file or directory, or 0 when it does not exist.

		_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0
		or later, and is 0 with older versions.

		@throws IllegalOperationError The object has no path (#2037).
	**/
	public var spaceAvailable(get, never):Float;

	/**
		The name of the character set that the operating system uses for text, such
		as `"windows-1252"`, as the `readMultiByte()` and `writeMultiByte()` methods
		take it.
	**/
	public static var systemCharset(get, never):String;
	public var url(get, set):String;

	/**
		The user's directory.

		On Windows, this is the parent of the My Documents directory (for example, C:\Documents and Settings\userName).
		On Mac OS, it is /Users/userName. On Linux, it is /home/userName.

		The userDirectory property provides a way to reference the user directory that works across platforms. If you
		set the nativePath or url property of a File object directly, it will only work on the platform for which that
		path is valid.

		If an operating system does not support a user directory, a suitable directory in the file system is used
		instead.

		The following code outputs a list of files and directories contained in the root level of the user directory:

		```haxe
		import openfl.filesystem.File;

		var files:Array = File.userDirectory.listDirectory();
		for (i in 0...files.length) {
			trace(files[i].nativePath);
		}
		```

		@see [Working with File objects in OpenFL](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-file-objects-in-openfl.html)
	**/
	public static var userDirectory(get, never):File;

	/**
	 * Reads the contents of a file as a `ByteArray`.
	 *
	 * @param path The path to the file.
	 * @return A `ByteArray` containing the file's contents.
	 */
	public static inline function getFileBytes(path:String):ByteArray
	{
		return HaxeFile.getBytes(path);
	}

	/**
	 * Reads the contents of a file as a `String`.
	 *
	 * @param path The path to the file.
	 * @return A `String` containing the file's contents.
	 */
	public static inline function getFileText(path:String):String
	{
		return HaxeFile.getContent(path);
	}

	/**
	 * Saves a `ByteArray` to a file.
	 *
	 * @param path The path where the file should be saved.
	 * @param bytes The `ByteArray` to write to the file.
	 */
	public static inline function saveBytes(path:String, bytes:ByteArray):Void
	{
		HaxeFile.saveBytes(path, bytes);
	}

	/**
	 * Saves a `String` as a text file.
	 *
	 * @param path The path where the file should be saved.
	 * @param text The `String` content to write to the file.
	 */
	public static inline function saveText(path:String, text:String):Void
	{
		HaxeFile.saveContent(path, text);
	}

	#if windows
	@:noCompletion private static var __driveLetters:Array<String> = [
		"A:\\", "B:\\", "C:\\", "D:\\", "E:\\", "F:\\", "G:\\", "H:\\", "I:\\", "J:\\", "K:\\", "L:\\", "M:\\", "N:\\", "O:\\", "P:\\", "Q:\\", "R:\\",
		"S:\\", "T:\\", "U:\\", "V:\\", "W:\\", "X:\\", "Y:\\", "Z:\\"
	];
	#end

	@:noCompletion private var __fileDialog:#if (lime && !macro) FileDialog #else Dynamic #end;
	@:noCompletion private var __fileWorker:BackgroundWorker;

	/**
		The constructor function for the File class.

		If you pass a path argument, the File object points to the specified path, and the nativePath property and and url
		property are set to reflect that path.

		Although you can pass a path argument to specify a file path, consider whether doing so may result in platform-specific
		code. For example, a native path such as "C:\\Documents and Settings\\bob\\Desktop" or a URL such as
		"file:///C:/Documents%20and%20Settings/bob/Desktop" is only valid on Windows. It is far better to use the following
		static properties, which represent commonly used directories, and which are valid on all platforms:

			*File.applicationDirectory
			*File.applicationStorageDirectory
			*File.desktopDirectory
			*File.documentsDirectory
			*File.userDirectory

		You can then use the resolvePath() method to get a path relative to these directories. For example, the following code
		sets up a File object to point to the settings.xml file in the application storage directory:

		```haxe
		var file:File = File.applicationStorageDirectory.resolvePath("settings.xml");
		```

		@param path	The path to the file. You can specify the path by using either a URL or native path (platform-specific)
		notation.
		@throws ArgumentError The syntax of the path parameter is invalid.
	**/
	public function new(path:String = null)
	{
		super();

		if (path == null)
		{
			return;
		}

		if (~/^(file|app|app-storage):/i.match(path))
		{
			url = path;
		}
		else
		{
			nativePath = path;
		}
	}

	/**
		Displays a file-browsing dialog box that lets the user select a file to upload.
	**/
	override public function browse(typeFilter:Array<FileFilter> = null):Bool
	{
		browseForOpen("Open", typeFilter);
		return false;
	}

	/**
		Displays a directory chooser dialog box, in which the user can select a directory.  When the user selects the
		directory, the select event is dispatched. The target property of the select event is the File object pointing to
		the selected directory.

		The directory chooser dialog is not always displayed in front of windows that are "owned" by another window
		(windows that have a non-null owner property). To avoid window ordering issues, hide owned windows before calling
		this method.

		@param title The string that is displayed in the title bar of the dialog box.
		@event cancel Dispatched when the user clicks the Cancel button in the Open File dialog box.
		@event select Dispatched when the user selects a directory and closes the directory chooser dialog box.
		@throws IllegalOperationError A browse operation (browseForOpen(), browseForOpenMultiple(), browseForSave(),
		browseForDirectory()) is currently running.

		The following code uses the File.browseForDirectory() method to let the user select a directory. When the directory
		is selected, the code lists the contents of the selected directory in the trace() output.

		```haxe
		import openfl.filesystem.File;
		import openfl.events.Event;

		var directory:File = File.documentsDirectory;

		try
		{
			directory.browseForDirectory("Select Directory");
			directory.addEventListener(Event.SELECT, directorySelected);
		}
		catch (error:Dynamic)
		{
			trace("Failed: " + error);
		}

		function directorySelected(event:Event):Void
		{
			directory = cast(event.target, File);
			var files:Array = directory.getDirectoryListing();
			for(i in 0...files.length)
			{
				trace(files[i].name);
			}
		}
		```
	**/
	public function browseForDirectory(title:String):Void
	{
		if (__fileDialog != null)
		{
			throw new IllegalOperationError("File Dialog is already open.");
		}
		#if (lime && !macro)
		__fileDialog = new FileDialog();
		__fileDialog.onSelect.add(__dispatchSelect, true);
		__fileDialog.onCancel.add(__dispatchCancel);
		__fileDialog.browse(OPEN_DIRECTORY, null, __path, title);
		#end
	}

	/**
		Displays the Open File dialog box, in which the user can select a file to open.

		When the user selects the file, the select event is dispatched. The target property of the select event is the File
		object pointing to the selected file.

		The Open File dialog is not always displayed in front of windows that are "owned" by another window (windows that
		have a non-null owner property). To avoid window ordering issues, hide owned windows before calling this method.

		@param title The string that is displayed in the title bar of the dialog box.
		@param typeFilter An array of FileFilter instances used to filter the files that are displayed in the dialog box.
		If you omit this parameter, all files are displayed. For more information, see the FileFilter class.
		@event cancel Dispatched when the user clicks the Cancel button in the Open File dialog box.
		@event select Dispatched when the user selects a directory and closes the directory chooser dialog box.
		@throws IllegalOperationError A browse operation (browseForOpen(), browseForOpenMultiple(), browseForSave(),
		browseForDirectory()) is currently running.
		@throws SecurityError The application does not have the necessary permissions.

		The following code uses the File.browseForOpen() method to let the user choose a text file. When the file is
		selected, the code reads the file data into a string.

		```haxe
		import openfl.filesystem.*;
		import openfl.events.Event;
		import openfl.net.FileFilter;

		var fileToOpen:File = new File();
		var txtFilter:FileFilter = new FileFilter("Text", "*.as;*.css;*.html;*.txt;*.xml");

		try
		{
			fileToOpen.browseForOpen("Open", [txtFilter]);
			fileToOpen.addEventListener(Event.SELECT, fileSelected);
		}
		catch (error:Dynamic)
		{
			trace("Failed: " + error);
		}

		function fileSelected(event:Event):Void
		{
			var stream:FileStream = new FileStream();
			stream.open(event.target, FileMode.READ);
			var fileData:String = stream.readUTFBytes(stream.bytesAvailable);
			trace(fileData);
		}
		```
	**/
	public function browseForOpen(title:String, typeFilter:Array<FileFilter> = null)
	{
		if (__fileDialog != null)
		{
			throw new IllegalOperationError("File Dialog is already open.");
		}
		#if (lime && !macro)
		__fileDialog = new FileDialog();
		__fileDialog.onSelect.add(__dispatchSelect, true);
		__fileDialog.onCancel.add(__dispatchCancel);
		__fileDialog.browse(OPEN, __getFilterTypes(typeFilter), __path, title);
		#end
	}

	/**
		Displays the Open File dialog box, in which the user can select one or more files to open.

		When the user selects the files, the selectMultiple event is dispatched. The target property of the select event
		is this File object. Unlike browseForOpen(), with the browseForOpenMultiple() method, this File object is not
		updated to reference any of the chosen files. Instead, the resulting selectMultiple event contains an array of
		the chosen files.

		The Open File dialog is not always displayed in front of windows that are "owned" by another window (windows that
		have a non-null owner property). To avoid window ordering issues, hide owned windows before calling this method.

		@param title The string that is displayed in the title bar of the dialog box.
		@param typeFilter An array of FileFilter instances used to filter the files that are displayed in the dialog box.
		If you omit this parameter, all files are displayed. For more information, see the FileFilter class.
		@event cancel Dispatched when the user clicks the Cancel button in the Open File dialog box.
		@event select Dispatched when the user selects a directory and closes the directory chooser dialog box.
		@throws IllegalOperationError A browse operation (browseForOpen(), browseForOpenMultiple(), browseForSave(),
		browseForDirectory()) is currently running.
		@throws SecurityError The application does not have the necessary permissions.

		The following code uses the File.browseForOpenMultiple() method to let the user choose multiple files. When the
		files are selected, the code outputs the paths for the selected files.

		```haxe
		import openfl.filesystem.*;
		import openfl.events.FileListEvent;

		var docsDir:File = File.documentsDirectory;
		try
		{
			docsDir.browseForOpenMultiple("Select Files");
			docsDir.addEventListener(FileListEvent.SELECT_MULTIPLE, filesSelected);
		}
		catch (error:Dynamic)
		{
			trace("Failed: " + error);
		}

		function filesSelected(event:FileListEvent):Void
		{
			for (i in 0...event.files.length)
			{
				trace(event.files[i].nativePath);
			}
		}
		```
	**/
	public function browseForOpenMultiple(title:String, typeFilter:Array<FileFilter> = null):Void
	{
		if (__fileDialog != null)
		{
			throw new IllegalOperationError("File Dialog is already open.");
		}
		#if (lime && !macro)
		__fileDialog = new FileDialog();
		__fileDialog.onSelectMultiple.add(__dispatchSelectMultiple, true);
		__fileDialog.onCancel.add(__dispatchCancel);
		__fileDialog.browse(OPEN_MULTIPLE, __getFilterTypes(typeFilter), __path, title);
		#end
	}

	/**
		Displays the Save File dialog box, in which the user can select a file destination.

		When the user selects the file, the select event is dispatched. The target property of the select event is the
		File object pointing to the selected Save destination.

		The Save File dialog is not always displayed in front of windows that are "owned" by another window (windows
		that have a non-null owner property). To avoid window ordering issues, hide owned windows before calling this
		method.

		@param title The string that is displayed in the title bar of the dialog box.
		If you omit this parameter, all files are displayed. For more information, see the FileFilter class.
		@event cancel Dispatched when the user clicks the Cancel button in the Open File dialog box.
		@event select Dispatched when the user selects a directory and closes the directory chooser dialog box.
		@throws IllegalOperationError A browse operation (browseForOpen(), browseForOpenMultiple(), browseForSave(),
		browseForDirectory()) is currently running.
		@throws SecurityError The application does not have the necessary permissions.

		The following code uses the File.browseForSave() method to let the user select a path for saving a file. When
		the files are selected, the code saves data to the selected file path.

		```haxe
		import openfl.filesystem.*;
		import openfl.events.Event;

		var docsDir:File = File.documentsDirectory;
		try
		{
			docsDir.browseForSave("Save As");
			docsDir.addEventListener(Event.SELECT, saveData);
		}
		catch (error:Dynamic)
		{
			trace("Failed: " + error);
		}

		function saveData(event:Event):Void
		{
			var newFile:File = cast(event.target, File);
			var str:String = "Hello.";
			if (!newFile.exists)
			{
				var stream:FileStream = new FileStream();
				stream.open(newFile, FileMode.WRITE);
				stream.writeUTFBytes(str);
				stream.close();
			}
		}
		```
	**/
	public function browseForSave(title:String):Void
	{
		if (__fileDialog != null)
		{
			throw new IllegalOperationError("File Dialog is already open.");
		}
		#if (lime && !macro)
		__fileDialog = new FileDialog();
		__fileDialog.onSelect.add(__dispatchSelect, true);
		__fileDialog.onCancel.add(__dispatchCancel);
		__fileDialog.browse(SAVE, null, __path, title);
		#end
	}

	/**
		Cancels any pending asynchronous operation.
	**/
	override public function cancel():Void
	{
		// an upload or a download, whose end is told by no event
		super.cancel();

		if (__fileWorker == null) return;

		__fileWorker.cancel();
		__fileWorker = null;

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

	/**
		Canonicalizes the File path.

		If the File object represents an existing file or directory, canonicalization adjusts the path so that it
		matches the case of the actual file or directory name. If the File object is a symbolic link,
		canonicalization adjusts the path so that it matches the file or directory that the link points to,
		regardless of whether the file or directory that is pointed to exists. On case sensitive file systems (such
		as Linux), when multiple files exist with names differing only in case, the canonicalize() method adjusts
		the path to match the first file found (in an order determined by the file system).

		The following code shows how to use the canonicalize() method to find the correct capitalization of a
		directory name. Before running this example, create a directory named _OpenFL Test_ on the desktop of your computer.

		```haxe
		import openfl.filesystem.*;

		var path:File = File.desktopDirectory.resolvePath("openfl test");
		trace(path.nativePath);
		path.canonicalize();
		trace(path.nativePath); // ...\OpenFL Test
		```
	**/
	public function canonicalize():Void
	{
		__checkPath();

		var parts = __splitPath(__path);
		var path = parts.shift();
		// a relative path, which Flash refuses
		if (path == "") return;

		#if windows
		var isShare = StringTools.startsWith(path, "\\\\");
		if (!isShare) path = path.toUpperCase();
		#end

		#if (windows || mac || ios)
		// generally, file systems on Windows and macOS are not
		// case-sensitive, but file systems on Linux are.
		// technically, Windows and macOS file systems (or, sometimes,
		// individual directories) can be configured to be
		// case-sensitive, but that's rare.
		// ideally, we should detect case-sensitivity, instead of
		// assuming, but this is good enough for now.
		var isKnown = true;

		for (i in 0...parts.length)
		{
			var items:Array<String> = null;

			#if windows
			// the shares of a server can't be listed
			if (isShare && i == 0) items = [];
			#end

			if (isKnown && items == null)
			{
				try
				{
					items = FileSystem.readDirectory(path);
				}
				catch (e:Dynamic) {}
			}

			// the directory doesn't exist, or it may not be read, and the names from here on stay what they are
			if (items == null) isKnown = false;

			var name = parts[i];

			if (isKnown && items.indexOf(name) == -1)
			{
				for (item in items)
				{
					if (item.toLowerCase() == name.toLowerCase())
					{
						name = item;
						break;
					}
				}
			}

			path = __joinPath([path, name]);
		}
		#else
		parts.unshift(path);
		path = __joinPath(parts);
		#end

		__updateFileStats(path);
		__path = path;
	}

	/**
		Returns a copy of this File object. Event registrations are not copied.

		Note: This method does not copy the file itself. It simply makes a copy of the instance of the Haxe
		File object. To copy a file, use the copyTo() method.
	**/
	public function clone():File
	{
		var file = new File();
		if (__path != null) file.__setPath(__path);
		return file;
	}

	/**
		Copies the file or directory at the location specified by this File object to the location
		specified by the newLocation parameter. The copy process creates any required parent directories
		(if possible). When overwriting files using copyTo(), the file attributes are also overwritten.

		@param newLocation The target location of the new file. Note that this File object specifies the
		resulting (copied) file or directory, not the path to the containing directory.
		@param overwrite If false, the copy fails if the file specified by the target parameter already
		exists. If true, the operation overwrites existing file or directory of the same name.
		@throws IOError The source does not exist; or the source could not be copied to the target; or
		the source and destination refer to the same file or folder and overwrite is set to true. On
		Windows, you cannot copy a file that is open or a directory that contains a file that is open.
		@throws SecurityError The application does not have the necessary permissions.

		The following code shows how to use the copyTo() method to copy a file. Before running this code,
		create a test1.txt file in the AIR Test subdirectory of the documents directory on your computer.
		The resulting copied file is named test2.txt, and it is also in the OpenFL Test subdirectory. When
		you set the overwrite parameter to true, the operation overwrites any existing test2.txt file.

		```haxe
		import openfl.filesystem.File;
		import openfl.events.Event;

		var sourceFile:FileReference = File.documentsDirectory;
		sourceFile = sourceFile.resolvePath("OpenFL Test/test1.txt");
		var destination:FileReference = File.documentsDirectory;
		destination = destination.resolvePath("OpenFL Test/test2.txt");

		if (sourceFile.copyTo(destination, true)) {
			trace("Done.");
		}
		```

		The following code shows how to use the copyTo() method to copy a file. Before running this code,
		create a test1.txt file in the OpenFL Test subdirectory of the home directory on your computer. The
		resulting copied file is named test2.txt. The try and catch statements show how to respond to errors.

		```haxe
		import openfl.filesystem.File;

		var sourceFile:File = File.documentsDirectory;
		sourceFile = sourceFile.resolvePath("OpenFL Test/test1.txt");
		var destination:File = File.documentsDirectory;
		destination = destination.resolvePath("OpenFL Test/test2.txt");

		try
		{
			sourceFile.copyTo(destination, true);
		}
		catch (error:Dynamic)
		{
			trace("Error: " + error);
		}
		```

		@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	**/
	public function copyTo(newLocation:FileReference, overwrite:Bool = false):Void
	{
		__checkPath();
		var newPath = __getDestination(newLocation);
		__checkCopy(newPath, overwrite);
		__copy(newPath);
	}

	/**
		Begins copying the file or directory at the location specified by this File object to the
		location specified by the destination parameter.

		Upon completion, either a complete event (successful) or an ioError event (unsuccessful) is dispatched.
		The copy process creates any required parent directories (if possible).

		@param newLocation The target location of the new file. Note that this File object specifies the
		resulting (copied) file or directory, not the path to the containing directory.
		@param overwrite If false, the copy fails if the file specified by the target parameter already
		exists. If true, the operation overwrites existing file or directory of the same name.
		@event complete Dispatched when the file or directory has been successfully copied.
		@event ioError The source does not exist; or the source could not be copied to the target; or the source
		and destination refer to the same file or folder and overwrite is set to true. On Windows, you cannot
		copy a file that is open or a directory that contains a
		file that is open.
		@throws SecurityError The application does not have the necessary permissions to write to the destination.

		The following code shows how to use the copyToAsync() method to copy a file. Before running this code,
		be sure to create a test1.txt file in the OpenFL Test subdirectory of the documents directory on your computer.
		The resulting copied file is named test2.txt, and it is also in the _OpenFL Test_ subdirectory. When you set the
		overwrite parameter to true, the operation overwrites any existing test2.txt file.

		```haxe
		import openfl.filesystem.File;
		import openfl.events.Event;

		var sourceFile:File = File.documentsDirectory;
		sourceFile = sourceFile.resolvePath("OpenFL Test/test1.txt");
		var destination:File = File.documentsDirectory;
		destination = destination.resolvePath("OpenFL Test/test2.txt");

		sourceFile.copyToAsync(destination, true);
		sourceFile.addEventListener(Event.COMPLETE, fileCopiedHandler);

		function fileCopiedHandler(event:Event):Void {
			trace("Done.");
		}
		```

		@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	**/
	public function copyToAsync(newLocation:FileReference, overwrite:Bool = false):Void
	{
		__checkPath();
		var source = __fromPath(__path);
		var target = __fromPath(__getDestination(newLocation));

		__runAsync(source, function():Event
		{
			source.copyTo(target, overwrite);
			return new Event(Event.COMPLETE);
		});
	}

	/**
		Creates the specified directory and any necessary parent directories. If the directory already exists,
		no action is taken.

		@throws	IOError The directory did not exist and could not be created.
		@throws SecurityError The application does not have the necessary permissions.

		The following code moves a file named test.txt on the desktop to the OpenFL Test subdirectory of the
		documents directory. The call to the createDirectory() method ensures that the _OpenFL Test_ directory
		exists before the file is moved.

		```haxe
		import openfl.filesystem.*;

		var source:File = File.desktopDirectory.resolvePath("test.txt");
		var target:File = File.documentsDirectory.resolvePath("OpenFL Test/test.txt");
		var targetParent:File = target.parent;
		targetParent.createDirectory();
		source.moveTo(target, true);
		```

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public function createDirectory():Void
	{
		__checkPath();

		try
		{
			__createDirectories(__path);
		}
		catch (e:Dynamic)
		{
			var parts = __splitPath(__path);
			var isInFile = false;

			while (parts.length > 1)
			{
				parts.pop();
				var path = __joinPath(parts);

				if (path != "" && FileSystem.exists(path))
				{
					isInFile = !FileSystem.isDirectory(path);
					break;
				}
			}

			throw __createError(isInFile ? 3002 : 2038);
		}
	}

	/**
		Deletes the directory.

		@param deleteDirectoryContents Specifies whether or not to delete a directory that contains files or
		subdirectories. When false, if the directory contains files or directories, a call to this method throws
		an exception.
		@throws	IOError The directory does not exist, or the directory could not be deleted. On Windows, you
		cannot delete a directory that contains a file that is open.
		@throws SecurityError The application does not have the necessary permissions to delete the directory.

		The following code creates an empty directory and then uses the deleteDirectory() method to delete the directory.

		```haxe
		import openfl.filesystem.File;

		var directory:File = File.documentsDirectory.resolvePath("Empty Junk Directory/");
		File.createDirectory(directory);
		trace(directory.exists); // true
		directory.deleteDirectory();
		trace(directory.exists); // false
		```

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public function deleteDirectory(deleteDirectoryContents:Bool = false):Void
	{
		__checkPath();
		if (!exists) throw __createError(3003);
		if (!isDirectory) throw __createError(3007);

		if (__isLink(__path))
		{
			__deleteLink(__path);
		}
		else if (__deleteUntold(__path))
		{
			return;
		}
		else if (deleteDirectoryContents)
		{
			try
			{
				__deleteTree(__path);
			}
			catch (e:Dynamic)
			{
				throw __createError(2038);
			}
		}
		else if (FileSystem.readDirectory(__path).length > 0)
		{
			throw __createError(3010);
		}
		else
		{
			__deleteEmptyDirectory(__path);
		}
	}

	/**
		Deletes the directory asynchronously.

		@param deleteDirectoryContents Specifies whether or not to delete a directory that contains files or
		subdirectories. When false, if the directory contains files or directories, a call to this method throws
		an exception.
		@event complete Dispatched when the directory has been deleted successfully.
		@event ioError The directory does not exist or could not be deleted. On Windows, you cannot delete a
		directory that contains a file that is open.
		@throws SecurityError The application does not have the necessary permissions to delete the directory.

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public function deleteDirectoryAsync(deleteDirectoryContents:Bool = false):Void
	{
		__checkPath();
		var source = __fromPath(__path);

		__runAsync(source, function():Event
		{
			source.deleteDirectory(deleteDirectoryContents);
			return new Event(Event.COMPLETE);
		});
	}

	/**
		Deletes the file.

		@throws	IOError The file does not exist, or could not be deleted. On Windows, you
		cannot delete a file that is currently open.
		@throws SecurityError The application does not have the necessary permissions to delete the file.

		The following code creates a temporary file and then calls the deleteFile() method to delete it.

		```haxe
		import openfl.filesystem.*;

		var file:File = File.createTempFile();
		trace(file.exists); // true
		file.deleteFile();
		trace(file.exists); // false
		```

		@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	**/
	public function deleteFile():Void
	{
		__checkPath();
		__deleteFile(__path);
	}

	/**
		Deletes the file asynchronously.

		@event complete Dispatched when the file has been deleted successfully.
		@event ioError The file does not exist or could not be deleted. On Windows, you cannot delete a
		a file that is currently open.
		@throws SecurityError The application does not have the necessary permissions to delete the file.

		@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	**/
	public function deleteFileAsync():Void
	{
		__checkPath();
		var source = __fromPath(__path);

		__runAsync(source, function():Event
		{
			source.deleteFile();
			return new Event(Event.COMPLETE);
		});
	}

	/**
		Returns an array of File objects corresponding to files and directories in the directory
		represented by this File object. This method does not explore the contents of subdirectories.

		The following code shows how to use the getDirectoryListing() method to enumerate the contents of the
		user directory.

		```haxe
		import openfl.filesystem.File;

		var directory:File = File.userDirectory;
		var list:Array = directory.getDirectoryListing();
		for (i in 0...list.length) {
			trace(list[i].nativePath);
		}
		```

		@returns Array An array of File objects.

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public function getDirectoryListing():Array<File>
	{
		__checkPath();
		if (!exists) throw __createError(3003);
		if (!isDirectory) throw __createError(3007);

		return __list();
	}

	/**
		Asynchronously retrieves an array of File objects corresponding to the contents of the
		directory represented by this File object.

		@event ioError You do not have adequate permissions to read this directory, or the directory does
		not exist.
		@event directoryListing The directory contents have been enumerated successfully. The contents
		event includes a files property, which is the resulting array of File objects.

		The following code shows how to use the getDirectoryListingAsync() method to enumerate the contents
		of the user directory.

		```haxe
		import openfl.filesystem.File;
		import openfl.events.FileListEvent;

		var directory:File = File.userDirectory;
		directory.getDirectoryListingAsync();
		directory.addEventListener(FileListEvent.DIRECTORY_LISTING, directoryListingHandler);

		function directoryListingHandler(event:FileListEvent):Void {
			var list:Array = event.files;
			for (i in 0...list.length) {
				trace(list[i].nativePath);
			}
		}
		```

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public function getDirectoryListingAsync():Void
	{
		__checkPath();

		// programs that catch what this throws have no listener
		if (!isDirectory && !hasEventListener(IOErrorEvent.IO_ERROR))
		{
			throw __createError(exists ? 3007 : 3003);
		}

		var source = __fromPath(__path);

		__runAsync(source, function():Event
		{
			if (!source.exists) throw __createError(3003);
			// in Flash the listing of a file is an empty one here
			return new FileListEvent(FileListEvent.DIRECTORY_LISTING, source.isDirectory ? source.__list() : []);
		});
	}

	/**
		Finds the relative path between two File paths.

		The relative path is the list of components that can be appended to (resolved against) this reference
		in order to locate the second (parameter) reference. The relative path is returned using the "/"
		separator character.

		Optionally, relative paths may include ".." references, but such paths will not cross conspicuous volume
		boundaries.

		@param ref A File object against which the path is given.
		@param useDotDot  Specifies whether the resulting relative path can use ".." components.
		@returns String The relative path between this file (or directory) and the ref file (or directory), if possible; otherwise null.
		@throws	ArgumentError The reference is null.
		@throws SecurityError The caller is not in the application security sandbox.
	**/
	public function getRelativePath(ref:FileReference, useDotDot:Bool = false):String
	{
		if (ref == null)
		{
			throw new ArgumentError("Error #2007: Parameter ref must be non-null.", 2007);
		}

		__checkPath();
		if (ref.__path == null) throw __createSequenceError();

		var parts = __splitPath(__path);
		var refParts = __splitPath(ref.__path);
		// another drive
		if (parts[0] != refParts[0]) return null;

		var same = 1;
		while (same < parts.length && same < refParts.length && parts[same] == refParts[same]) same++;

		var below = refParts.slice(same).join("/");

		if (same == parts.length)
		{
			if (same > 1 || refParts.length == 1) return below;

			// As in AIR a root has no path to what is in it, and with ".." a wrong one
			return useDotDot && parts[0] != "\\" ? "../" + below : null;
		}

		if (!useDotDot) return null;

		var dots = [for (i in same...parts.length) ".."].join("/");
		// as in AIR the path to a root ends with a slash
		return dots + (below != "" || refParts.length == 1 ? "/" : "") + below;
	}

	/**
		Reads the file into the `data` property.

		@event complete	The data is there.
		@event ioError	The file does not exist, or is a directory.
	**/
	override public function load():Void
	{
		// without a listener it completes with no data, as it has always done
		if (__path != null && (!exists || isDirectory) && hasEventListener(IOErrorEvent.IO_ERROR))
		{
			dispatchEvent(__createIoErrorEvent(__createError(2038)));
			return;
		}

		super.load();
	}

	/**
		Moves the file or directory at the location specified by this File object to the
		location specified by the destination parameter.

		To rename a file, set the destination parameter to point to a path that is in the
		file's directory, but with a different filename.

		The move process creates any required parent directories (if possible).

		@param newLocation The target location for the move. This object specifies the path to the
		resulting (moved) file or directory, not the path to the containing directory.
		@param overwrite If false, the move fails if the target file already exists. If true, the
		operation overwrites any existing file or directory of the same name.
		@throws	IOError  The source does not exist; or the destination exists and overwrite is set to
		false; or the source file or directory could not be moved to the target location; or the source
		and destination refer to the same file or folder and overwrite is set to true. On Windows, you
		cannot move a file that is open or a directory that contains a file that is open.
		@throws SecurityError The application does not have the necessary permissions to move the file.

		The following code shows how to use the moveTo() method to rename a file. The original filename
		is test1.txt and the resulting filename is test2.txt. Since both the source and destination File
		object point to the same directory (the Apollo Test subdirectory of the user's documents directory),
		the moveTo() method renames the file, rather than moving it to a new directory. Before running this
		code, create a test1.txt file in the OpenFL Test subdirectory of the documents directory on your
		computer. When you set the overwrite parameter to true, the operation overwrites any existing test2.txt
		file.

		```haxe
		import openfl.filesystem.File;
		import openfl.events.Event;

		var sourceFile:File = File.documentsDirectory;
		sourceFile = sourceFile.resolvePath("OpenFL Test/test1.txt");
		var destination:File = File.documentsDirectory;
		destination = destination.resolvePath("Apollo Test/test2.txt");

		try
		{
			sourceFile.moveTo(destination, true);
		}
		catch (error:Dynamic)
		{
			trace("Error: " + error);
		}
		```

		@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	**/
	public function moveTo(newLocation:FileReference, overwrite:Bool = false):Void
	{
		__checkPath();
		var newPath = __getDestination(newLocation);
		__checkCopy(newPath, overwrite);

		var isNew = !FileSystem.exists(newPath);
		var isTree = isDirectory;

		// what there is already of the new path
		var base = newPath;
		while (base != "" && !FileSystem.exists(base)) base = Path.directory(base);

		if (isNew)
		{
			var isMoved = false;

			try
			{
				__createDirectories(Path.directory(newPath));
				FileSystem.rename(__path, newPath);
				isMoved = true;
			}
			catch (e:Dynamic)
			{
				// it may be on another drive, where only a copy can go
			}

			// a link that was moved may lead nowhere now
			if (!exists && (isMoved || FileSystem.exists(newPath))) return;
		}

		if (isTree)
		{
			if (FileSystem.exists(newPath) && __isSameDirectory(__path, newPath)) throw __createError(3014);

			// C++ on Windows takes a link for there when what it leads to is gone, but it can't be read then
			var isReadable = __isReadable(base);

			if (!__checkWhileAway(function() return base == "" || (isReadable ? __isReadable(base) : FileSystem.exists(base))))
			{
				// The new path is in this directory, by another name of it, and the copy would be deleted with it
				if (isNew) __deleteEmptyDirectories(Path.directory(newPath), base);
				throw __createError(2038);
			}
		}

		var names = __copy(newPath);
		__checkCanceled();

		if (isTree)
		{
			// nothing is deleted before it is certain that all of it is somewhere else
			var hasAll = function():Bool
			{
				for (name in names)
				{
					if (!FileSystem.exists(__joinPath([newPath, name]))) return false;
				}

				return true;
			};

			if (!__checkWhileAway(hasAll)) throw __createError(2038);
			deleteDirectory(true);
			return;
		}

		try
		{
			__deleteFile(__path);
		}
		catch (e:Dynamic)
		{
			// a file that can't be moved is not in two places
			if (isNew && exists) __deleteFile(newPath);
			throw __createError(2038);
		}
	}

	/**
			Begins moving the file or directory at the location specified by this File object to
			the location specified by the newLocation parameter.

			To rename a file, set the destination parameter to point to a path that is in the file's directory, but
			with a different filename.

			The move process creates any required parent directories (if possible).

			@param newLocation The target location for the move. This object specifies the path to the
			resulting (moved) file or directory, not the path to the containing directory.
			@param overwrite If false, the move fails if the target file already exists. If true, the
			operation overwrites any existing file or directory of the same name.
			@event complete Dispatched when the file or directory has been successfully moved.
			@event ioError The source does not exist; or the destination exists and overwrite is false; or
			the source could not be moved to the target; or the source and destination refer to the same file
			or folder and overwrite is set to true. On Windows, you cannot move a file that is open or a directory
			that contains a file that is open.
			@throws SecurityError The application does not have the necessary permissions to move the file.

			The following code shows how to use the moveToAsync() method to rename a file. The original filename
			is test1.txt and the resulting name is test2.txt. Since both the source and destination File object
			point to the same directory (the _OpenFL Test_ subdirectory of the user's documents directory), the
			moveToAsync() method renames the file, rather than moving it to a new directory. Before running this
			code, create a test1.txt file in the _OpenFL Test_ subdirectory of the documents directory on your
			computer. When you set overwrite parameter to true, the operation overwrites any existing test2.txt file.

			```haxe
			import openfl.filesystem.File;
			import openfl.events.Event;

			var sourceFile:File = File.documentsDirectory;
			sourceFile = sourceFile.resolvePath("OpenFL Test/test1.txt");
			var destination:File = File.documentsDirectory;
			destination = destination.resolvePath("OpenFL Test/test2.txt");

			sourceFile.moveToAsync(destination, true);
			sourceFile.addEventListener(Event.COMPLETE, fileMoveCompleteHandler);

			function fileMoveCompleteHandler(event:Event):Void
			{
				trace("Done.")
			}
		```

		@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	**/
	public function moveToAsync(newLocation:FileReference, overwrite:Bool = false):Void
	{
		__checkPath();
		var source = __fromPath(__path);
		var target = __fromPath(__getDestination(newLocation));

		__runAsync(source, function():Event
		{
			source.moveTo(target, overwrite);
			return new Event(Event.COMPLETE);
		});
	}

	/**
		Moves the file or directory to the trash of the operating system, from where
		the user can restore it.

		_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0
		or later, and is an error with older versions.

		@throws IllegalOperationError The object has no path (#2037).
		@throws IOError The file or directory does not exist (#3003), or it could not
						be moved to the trash (#2038), as when it is open.
	**/
	public function moveToTrash():Void
	{
		__checkPath();
		if (!exists) throw __createError(3003);
		if (!#if (lime >= "8.4.0") System.moveToTrash(__path) #else false #end) throw __createError(2038);
	}

	/**
		Moves the file or directory to the trash of the operating system, from where
		the user can restore it, without waiting until it is there.

		_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0
		or later, and is an error with older versions.

		@event complete Dispatched when the file or directory is in the trash.
		@event ioError Dispatched when it does not exist, or could not be moved.
		@throws IllegalOperationError The object has no path (#2037).
	**/
	public function moveToTrashAsync():Void
	{
		__checkPath();
		var source = __fromPath(__path);

		__runAsync(source, function():Event
		{
			source.moveToTrash();
			return new Event(Event.COMPLETE);
		});
	}

	/**
		Opens the file in the application registered by the operating system to open this file type.
	**/
	public function openWithDefaultApplication():Void
	{
		System.openFile(__path);
	}

	/**
		Creates a new File object with a path relative to this File object's path, based on the path
		parameter (a string).

		You can use a relative path or absolute path as the path parameter.

		If you specify a relative path, the given path is "appended" to the path of the File object. However, use
		of ".." in the path can return a resulting path that is not a child of the File object. The resulting
		reference need not refer to an actual file system location.

		If you specify an absolute file reference, the method returns the File object pointing to that path. The
		absolute file reference should use valid native path syntax for the user's operating system (such as
		"C:\\test" on Windows). Do not use a URL (such as "file:///c:/test") as the path parameter.

		All resulting paths are normalized as follows:

			Any "." element is ignored.
			Any ".." element consumes its parent entry.
			No ".." reference that reaches the file system root or the application-persistent storage root passes
			that node; it is ignored.

		You should always use the forward slash (/) character as the path separator. On Windows, you can also use
		the backslash (\) character, but you should not. Using the backslash character can lead to applications
		that do not work on other platforms.

		Filenames and directory names are case-sensitive on Linux.

		@param path The path to append to this File object's path (if the path parameter is a relative path); or
		the path to return (if the path parameter is an absolute path).
		@returns File A new File object pointing to the resulting path.
	**/
	public function resolvePath(path:String):File
	{
		if (path == null)
		{
			throw new ArgumentError("Error #2007: Parameter path must be non-null.", 2007);
		}

		if (~/^(app|app-storage|file):\//i.match(path)) return new File(path);

		#if windows
		// A path that only begins with a slash is absolute in AIR, but has always been a relative one here
		if (~/^([A-Za-z]:([\\\/]|$)|\\\\)/.match(path)) return new File(path);
		path = __replaceWindowsEnvVars(path);
		#end

		__checkPath();
		return __fromPath(__path + separator + path);
	}

	/**
		Returns a reference to a new temporary directory. This is a new directory in the system's
		temporary directory path.

		This method lets you identify a new, unique directory, without having to query the system to
		see that the directory is new and unique.

		You may want to delete the temporary directory before closing the application, since on some
		devices it is not deleted automatically.

		The following code uses the createTempFile() method to obtain a reference to a new temporary
		directory.

		```haxe
		import openfl.File;

		var temp:File = File.createTempDirectory();
		trace(temp.nativePath);
		```

		Each time you run this code, a new (unique) file is created.

		@returns File A File object referencing the new temporary directory.

		@see [Working with directories](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-directories.html)
	**/
	public static function createTempDirectory():File
	{
		var directory = new File(__getTempPath(true));
		directory.createDirectory();
		return directory;
	}

	/**
		Returns a reference to a new temporary file. This is a new file in the system's temporary
		directory path.

		This method lets you identify a new, unique file, without having to query the system to see that
		the file is new and unique.

		You may want to delete the temporary file before closing the application, since it is not deleted
		automatically.

		The following code uses the createTempFile() method to obtain a reference to a new temporary file.

		```haxe
		import openfl.File;

		var temp:File = File.createTempFile();
		trace(temp.nativePath);
		```

		@returns File A File object referencing the new temporary file;

		@see [Working with files](https://books.openfl.org/openfl-developers-guide/working-with-the-file-system/working-with-files.html)
	**/
	public static function createTempFile():File
	{
		var path = __getTempPath(false);
		HaxeFile.saveContent(path, "");
		return new File(path);
	}

	/**
		Returns an array of File objects, listing the file system root directories.

		For example, on Windows this is a list of volumes such as the C: drive and the D: drive. An empty
		drive, such as a CD or DVD drive in which no disc is inserted, is not included in this array. On Mac
		OS and Linux, this method always returns the unique root directory for the machine (the "/" directory)

		On file systems for which the root is not readable, such as the Android file system, the properties of
		the returned File object do not always reflect the true value. For example, on Android, the
		spaceAvailable property reports 0.

		The following code outputs a list of root directories:

		```haxe
		import flash.filesystem.File;
		var rootDirs:Array = File.getRootDirectories();

		for (i in 0...rootDirs.length) {
			trace(rootDirs[i].nativePath);
		}
		```

		@returns Array An array of File objects, listing the root directories.
	**/
	public static function getRootDirectories():Array<File>
	{
		#if windows
		var rootDirs:Array<File> = [];
		for (letter in __driveLetters)
		{
			if (FileSystem.exists(letter))
			{
				rootDirs.push(new File(letter));
			}
		}
		return rootDirs;
		#else
		return [new File(separator)];
		#end
	}

	@:noCompletion private function __dispatchCancel():Void
	{
		if (__fileDialog != null)
		{
			__fileDialog = null;
		}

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

	@:noCompletion private function __dispatchSelect(?filepath:String):Void
	{
		if (__fileDialog != null)
		{
			__fileDialog = null;
		}

		nativePath = filepath;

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

	@:noCompletion private function __dispatchSelectMultiple(?filepaths:Array<String>):Void
	{
		if (__fileDialog != null)
		{
			__fileDialog = null;
		}

		var files:Array<File> = [];

		for (filepath in filepaths)
		{
			files.push(new File(filepath));
		}

		this.dispatchEvent(new FileListEvent(FileListEvent.SELECT_MULTIPLE, files));
	}

	@:noCompletion private function __createIoErrorEvent(e:Dynamic):IOErrorEvent
	{
		if (hasEventListener(IOErrorEvent.IO_ERROR))
		{
			if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (e, Error))
			{
				var error = (e : Error);
				return new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, error.message, error.errorID);
			}
			else
			{
				return new IOErrorEvent(IOErrorEvent.IO_ERROR);
			}
		}
		return null;
	}

	@:noCompletion private function __getFilterTypes(typeFilter:Array<FileFilter>):String
	{
		var filterString:String = null;
		var filters:Array<String> = [];

		if (typeFilter != null)
		{
			for (filter in typeFilter)
			{
				var types:Array<String> = filter.extension.split(";");

				for (type in types)
				{
					filters.push(StringTools.replace(type, "*.", ""));
				}
			}

			filterString = filters.join(",");
		}

		#if (lime >= "8.0.1")
		return filterString;
		#else
		return filters[0];
		#end
	}

	@:noCompletion private static function __getTempPath(dir:Bool):String
	{
		var path = "";

		if (System.platformName == "Windows")
		{
			path = Sys.getEnv("TEMP");
		}
		else
		{
			path = Sys.getEnv("TMPDIR");

			if (path == null)
			{
				path = "/tmp";
			}
		}

		var tempPath = "";

		while (FileSystem.exists(tempPath = Path.join([path, "ofl" + Math.round(0xFFFFFF * Math.random()) + (dir ? "" : ".tmp")])))
		{
			// repeat
		}

		return dir ? Path.addTrailingSlash(tempPath) : tempPath;
	}

	#if windows
	@:noCompletion private function __replaceWindowsEnvVars(path:String):String
	{
		// replace all environment variables wrapped in %VAR_NAME%
		var pattern:EReg = ~/%([^%]+)%/g;
		return pattern.map(path, function(p)
		{
			var envVar = p.matched(1);
			var value = Sys.getEnv(envVar);
			return (value != null) ? value : p.matched(0);
		});
	}
	#end

	@:noCompletion private function __winGetHiddenAttr():Bool
	{
		// TODO don't use the command line for this.... instead we should add support in Lime to use
		// the win api.
		var process:Process = new Process('attrib "$nativePath"');
		var r:String = process.stdout.readLine();

		process.close();

		var s:String = r.split(nativePath)[0];
		var flag:Bool = s.indexOf(" H ") > -1;

		return flag;
	}

	@:noCompletion private function __updateFileStats(?path:String):Void
	{
		if (path == null)
		{
			path = __path;
			// a File without a path
			if (path == null) return;
		}

		if (FileSystem.exists(path))
		{
			creationDate = null;
			modificationDate = null;
			size = 0;

			try
			{
				var fileInfo = FileSystem.stat(path);
				creationDate = fileInfo.ctime;
				modificationDate = fileInfo.mtime;
				size = FileSystem.isDirectory(path) ? 0 : fileInfo.size;
			}
			catch (e:Dynamic)
			{
				// Haxe can't tell it for a link that leads nowhere, or for a large file on Windows
			}
		}
		else
		{
			creationDate = null;
			modificationDate = null;
			size = 0;
		}
		extension = Path.extension(path);
		type = extension;
		name = Path.withoutDirectory(path);
		#if windows
		if (name == "" && path.charAt(1) == ":") name = path.substr(0, 2);
		#end
	}

	/**
		Throws the errors of `copyTo()` and `moveTo()`, before anything is changed.
	**/
	@:noCompletion private function __checkCopy(newPath:String, overwrite:Bool):Void
	{
		var from = __getComparable(__path);
		var to = __getComparable(newPath);

		// The file would be emptied before it is read
		if (from == to) throw __createError(3014);
		if (!exists) throw __createError(3003);

		// In Flash nothing goes over the directory it is in. Here a directory has always been merged with it, as programs
		// do with an update, and only one that has something with the first name on the way to it would meet itself
		var start = __joinPath([to, ""]);

		if (StringTools.startsWith(from, start))
		{
			if (!overwrite || !isDirectory) throw __createError(3014);
			if (!__isReadable(__path)) throw __createError(2038);
			var firstName = from.substr(start.length).split(separator)[0];

			for (name in FileSystem.readDirectory(__path))
			{
				if (__getComparable(__joinPath([to, name])) == __joinPath([to, firstName])) throw __createError(3014);
			}
		}

		// In Flash a file takes the place of a directory, and a directory that of another one. Here directories have
		// always been merged, and nothing in the one that is there is deleted
		if (FileSystem.exists(newPath) && (!overwrite || (!isDirectory && FileSystem.isDirectory(newPath))))
		{
			throw __createError(3012);
		}

		// it would go on without an end
		if (StringTools.startsWith(to, __joinPath([from, ""]))) throw __createError(2038);
	}

	/**
		Adds the paths of all that is in the directory, from this one on. Those of directories end with a separator.
	**/
	@:noCompletion private function __addNames(names:Array<String>, path:String, start:String, isInLink:Bool):Void
	{
		for (name in FileSystem.readDirectory(path))
		{
			__checkCanceled();
			var child = __joinPath([path, name]);
			var isLink = __isLink(child);

			if (!__isDirectory(child))
			{
				names.push(start + name);
				continue;
			}

			names.push(start + name + separator);

			// AIR leaves the directory empty where there was a link. Here the copy has always had what the link stands
			// for, but a link in that one may lead back, without an end
			if (isLink && (isInLink || !__isReadable(child))) continue;
			__addNames(names, child, start + name + separator, isInLink || isLink);
		}
	}

	/**
		Ends the work of a thread that `cancel()` was called for, whose events nobody gets any more.
	**/
	@:noCompletion private function __checkCanceled():Void
	{
		if (__fileWorker != null && __fileWorker.canceled) throw __createError(2038);
	}

	@:noCompletion private function __checkPath():Void
	{
		if (__path == null) throw __createSequenceError();
	}

	/**
		Whether the `test` passes while the directory has another name, which it has back afterwards. On Windows this fails
		for a directory with an open file, and that has to be known before a part of it is deleted.
	**/
	@:noCompletion private function __checkWhileAway(test:Void->Bool):Bool
	{
		var path = __path;
		// the way to it may lead through a link that is in it, and would be gone with it
		if (!__isWindows()) path = __getOwnPath(path);
		var otherPath = __getFreePath(path);
		var result = false;

		try
		{
			FileSystem.rename(path, otherPath);
		}
		catch (e:Dynamic)
		{
			throw __createError(2038);
		}

		try
		{
			result = test();
		}
		catch (e:Dynamic) {}

		for (i in 0...100)
		{
			try
			{
				FileSystem.rename(otherPath, path);
				return result;
			}
			catch (e:Dynamic)
			{
				// a program that watches the directory may just look at something in it
				Sys.sleep(0.02);
			}
		}

		throw new IOError("Error #2038: File I/O Error. The directory is now " + otherPath, 2038);
	}

	/**
		Copies the file or the directory, and returns the names of all that is in the directory.
	**/
	@:noCompletion private function __copy(newPath:String):Array<String>
	{
		var isOver = FileSystem.exists(newPath) && !FileSystem.isDirectory(newPath);
		var names:Array<String> = [];

		try
		{
			if (isDirectory)
			{
				if (!isOver && __isSameDirectory(__path, newPath)) throw __createError(3014);

				// All names are taken before anything is changed, as the new directory may be in this one by another name
				__addNames(names, __path, "", false);
				if (isOver) FileSystem.deleteFile(newPath);
				__copyTree(names, newPath);
			}
			else
			{
				__copyFile(__path, newPath);
			}
		}
		catch (e:IOError)
		{
			throw e.errorID == 3014 ? e : __createError(isOver ? 3012 : 2038);
		}
		catch (e:Dynamic)
		{
			throw __createError(isOver ? 3012 : 2038);
		}

		return names;
	}

	@:noCompletion private function __copyFile(path:String, newPath:String):Void
	{
		__createDirectories(Path.directory(newPath));

		if (!FileSystem.exists(newPath))
		{
			__writeCopy(path, newPath);
			return;
		}

		if (FileSystem.isDirectory(newPath)) throw __createError(3012);

		// The two may be one file with two names, by a link, a drive of the network or a short name. It must not be
		// emptied then
		if (!__isWindows())
		{
			var stat = FileSystem.stat(path);
			var newStat = FileSystem.stat(newPath);
			if (stat.ino == newStat.ino && stat.dev == newStat.dev) throw __createError(3014);

			// it keeps its rights, and a link still leads to it
			__writeCopy(path, newPath);
			return;
		}

		// Windows doesn't tell it, so that the copy is made beside it first
		var copyPath = __getFreePath(newPath);
		__writeCopy(path, copyPath);

		try
		{
			FileSystem.deleteFile(newPath);
		}
		catch (e:Dynamic) {}

		if (FileSystem.exists(newPath))
		{
			FileSystem.deleteFile(copyPath);
			throw __createError(3012);
		}

		var isSame = false;

		try
		{
			HaxeFile.read(path, true).close();
		}
		catch (e:Dynamic)
		{
			isSame = true;
		}

		FileSystem.rename(copyPath, newPath);
		if (isSame) throw __createError(3014);
	}

	@:noCompletion private function __copyTree(names:Array<String>, newPath:String):Void
	{
		__createDirectories(newPath);

		for (name in names)
		{
			__checkCanceled();

			if (StringTools.endsWith(name, separator))
			{
				__createDirectories(__joinPath([newPath, name.substr(0, name.length - 1)]));
			}
			else
			{
				__copyFile(__joinPath([__path, name]), __joinPath([newPath, name]));
			}
		}
	}

	/**
		Makes the directory and those it is in. Haxe can't do it on a server on Windows, as it begins with the server.
	**/
	@:noCompletion private static function __createDirectories(path:String):Void
	{
		if (path == "" || FileSystem.exists(path)) return;

		#if (windows && (cpp || neko))
		if (StringTools.startsWith(path, "\\\\"))
		{
			var parent = Path.directory(path);
			if (parent != path) __createDirectories(parent);
			#if cpp
			cpp.NativeSys.sys_create_dir(path, 493);
			#else
			neko.Lib.load("std", "sys_create_dir", 2)(untyped path.__s, 493);
			#end
			return;
		}
		#end

		FileSystem.createDirectory(path);
	}

	/**
		Copies what is in the file, and leaves no new one that isn't whole.
	**/
	@:noCompletion private function __writeCopy(path:String, newPath:String):Void
	{
		var isNew = !FileSystem.exists(newPath);
		var input = HaxeFile.read(path, true);
		var output = null;

		try
		{
			output = HaxeFile.write(newPath, true);
			var bytes = Bytes.alloc(65536);
			var length = 0.0;

			while (true)
			{
				__checkCanceled();
				var count = 0;

				try
				{
					count = input.readBytes(bytes, 0, bytes.length);
				}
				catch (e:Eof)
				{
					// Haxe has the same error for the end of a file and for one that can't be read
					if (!input.eof()) throw e;
					break;
				}

				output.writeFullBytes(bytes, 0, count);
				length += count;
			}

			// a full drive may tell it only here
			output.flush();
			output.close();

			// and not each version of hxcpp tells it at all
			var size = __getFileSize(newPath);
			if (size >= 0 && length < 0x7FFFFFFF && length != size) throw __createError(2038);
		}
		catch (e:Dynamic)
		{
			input.close();

			if (output != null)
			{
				try
				{
					output.close();
				}
				catch (e:Dynamic) {}

				if (isNew) FileSystem.deleteFile(newPath);
			}

			throw e;
		}

		input.close();
	}

	@:noCompletion private static function __createError(id:Int):IOError
	{
		var text = switch (id)
		{
			case 3001: "File or directory access denied.";
			case 3002: "File or directory exists.";
			case 3003: "File or directory does not exist.";
			case 3007: "Not a directory.";
			case 3010: "Directory is not empty.";
			case 3012: "Cannot delete file or directory.";
			case 3013: "File or directory is in use.";
			case 3014: "Cannot copy or move a file or directory to overwrite a containing directory.";
			default: "File I/O Error.";
		}

		return new IOError("Error #" + id + ": " + text, id);
	}

	@:noCompletion private static function __createSequenceError():IllegalOperationError
	{
		return new IllegalOperationError("Error #2037: Functions called in incorrect sequence, or earlier call was unsuccessful.", 2037);
	}

	/**
		Deletes the directory and those it is in, up to the `base`, as far as there is nothing in them.
	**/
	@:noCompletion private static function __deleteEmptyDirectories(path:String, base:String):Void
	{
		while (path.length > base.length)
		{
			try
			{
				FileSystem.deleteDirectory(path);
			}
			catch (e:Dynamic) {}

			path = Path.directory(path);
		}
	}

	@:noCompletion private static function __deleteEmptyDirectory(path:String):Void
	{
		try
		{
			FileSystem.deleteDirectory(path);
		}
		catch (e:Dynamic) {}

		// C++ doesn't tell that it could not
		if (FileSystem.exists(path)) throw __createError(3001);
	}

	@:noCompletion private static function __deleteFile(path:String):Void
	{
		try
		{
			FileSystem.deleteFile(path);
		}
		catch (e:Dynamic)
		{
			if (!FileSystem.exists(path)) throw __createError(3003);

			#if windows
			if (!FileSystem.isDirectory(path))
			{
				var isWritable = true;

				try
				{
					HaxeFile.append(path, true).close();
				}
				catch (e:Dynamic)
				{
					isWritable = false;
				}

				if (isWritable) throw __createError(3013);
			}
			#end

			throw __createError(3001);
		}
	}

	@:noCompletion private static function __deleteLink(path:String):Void
	{
		#if windows
		try
		{
			FileSystem.deleteDirectory(path);
		}
		catch (e:Dynamic) {}

		// it may be the link of a file
		if (__isLink(path)) __deleteFile(path);
		#else
		__deleteFile(path);
		#end
	}

	@:noCompletion private function __deleteTree(path:String):Void
	{
		for (name in FileSystem.readDirectory(path))
		{
			__checkCanceled();
			var child = __joinPath([path, name]);

			// what a link stands for is somewhere else, and stays. It may also be gone
			if (__isLink(child)) __deleteLink(child);
			else if (__deleteUntold(child)) continue;
			else if (FileSystem.isDirectory(child)) __deleteTree(child);
			else __deleteFile(child);
		}

		__deleteEmptyDirectory(path);
	}

	/**
		Deletes a link that `__isLink()` can't tell with this version of Lime. Windows takes away the link to a directory as
		it does an empty directory, and refuses one with something in it.
	**/
	@:noCompletion private static function __deleteUntold(path:String):Bool
	{
		#if (lime >= "8.4.0")
		return false;
		#else
		if (!__isWindows() || (FileSystem.exists(path) && !FileSystem.isDirectory(path))) return false;

		try
		{
			FileSystem.deleteDirectory(path);
		}
		catch (e:Dynamic) {}

		if (FileSystem.exists(path)) return false;

		try
		{
			// or it was the link to a file that is gone
			FileSystem.deleteFile(path);
		}
		catch (e:Dynamic) {}

		return true;
		#end
	}

	/**
		A File for a path that is one already, in which nothing is replaced.
	**/
	@:noCompletion private static function __fromPath(path:String):File
	{
		var file = new File();
		file.__setPath(path);
		return file;
	}

	@:noCompletion private static function __getComparable(path:String):String
	{
		path = __joinPath(__splitPath(path));
		#if (windows || mac || ios)
		// as canonicalize() does
		path = path.toLowerCase();
		#end
		return path;
	}

	@:noCompletion private static function __getDestination(newLocation:FileReference):String
	{
		if (newLocation == null)
		{
			throw new TypeError("Error #2007: Parameter destination must be non-null.", 2007);
		}

		if (newLocation.__path == null) throw __createSequenceError();
		return newLocation.__path;
	}

	/**
		The path without links on the way to it, but not followed where it is a link itself.
	**/
	@:noCompletion private static function __getOwnPath(path:String):String
	{
		var directory = Path.directory(path);
		return __joinPath([FileSystem.fullPath(directory == "" ? separator : directory), Path.withoutDirectory(path)]);
	}

	/**
		The size of the file, or -1 if it can't be told, as Haxe can't for a large one on Windows.
	**/
	@:noCompletion private static function __getFileSize(path:String):Int
	{
		try
		{
			return FileSystem.stat(path).size;
		}
		catch (e:Dynamic) {}

		return -1;
	}

	@:noCompletion private static function __getFreePath(start:String):String
	{
		var path;

		do
		{
			path = start + "." + Math.round(0xFFFFFF * Math.random()) + ".tmp";
		}
		while (FileSystem.exists(path));

		return path;
	}

	@:noCompletion private static function __isDirectory(path:String):Bool
	{
		var isKnown = false;

		try
		{
			if (FileSystem.isDirectory(path)) return true;
			#if (windows && cpp)
			isKnown = cpp.NativeSys.sys_file_type(path) != null;
			#elseif windows
			FileSystem.stat(path);
			isKnown = true;
			#end
		}
		catch (e:Dynamic) {}

		// Haxe can't tell it for a link to a directory that is gone. For Flash it still is one
		return #if windows !isKnown && __isLink(path) #else false #end;
	}

	@:noCompletion private static function __isLink(path:String):Bool
	{
		#if (lime >= "8.4.0")
		return System.isSymbolicLink(path);
		#else
		if (__isWindows()) return false;

		try
		{
			return FileSystem.fullPath(path) != __getOwnPath(path);
		}
		catch (e:Dynamic) {}

		// Neko has no full path of a link that leads nowhere
		return true;
		#end
	}

	@:noCompletion private static function __isReadable(path:String):Bool
	{
		try
		{
			FileSystem.readDirectory(path);
			return true;
		}
		catch (e:Dynamic) {}

		return false;
	}

	/**
		Whether the two are one directory with two names.
	**/
	@:noCompletion private static function __isSameDirectory(path:String, otherPath:String):Bool
	{
		if (!FileSystem.exists(otherPath)) return false;

		var probePath = __getFreePath(__joinPath([otherPath, "ofl"]));

		try
		{
			FileSystem.createDirectory(probePath);
		}
		catch (e:Dynamic)
		{
			return false;
		}

		var isSame = FileSystem.exists(__joinPath([path, Path.withoutDirectory(probePath)]));
		FileSystem.deleteDirectory(probePath);
		return isSame;
	}

	@:noCompletion private static function __isWindows():Bool
	{
		// a build for Neko need not be made for Windows to run there
		return #if windows true #else Sys.systemName() == "Windows" #end;
	}

	/**
		The path of the parts that `__splitPath()` gives.
	**/
	@:noCompletion private static function __joinPath(parts:Array<String>):String
	{
		var root = parts[0];
		var path = parts.slice(1).join(separator);
		if (root == "" || parts.length == 1 || root.charAt(root.length - 1) == separator) return root + path;
		return root + separator + path;
	}

	@:noCompletion private function __list():Array<File>
	{
		return [for (name in FileSystem.readDirectory(__path)) __fromPath(__joinPath([__path, name]))];
	}

	/**
		Does the work on another thread and dispatches the event it returns, or `ioError` for what it throws. The work is
		done with the `source`, since this File may be given another path meanwhile.
	**/
	@:noCompletion private function __runAsync(source:File, work:Void->Event):Void
	{
		// Another one may be started before this one ends
		var worker = new BackgroundWorker();
		__fileWorker = worker;
		source.__fileWorker = worker;

		worker.onError.add(function(e:Dynamic):Void
		{
			if (__fileWorker == worker) __fileWorker = null;
			throw e;
		});
		worker.onComplete.add(function(event:Event):Void
		{
			if (__fileWorker == worker) __fileWorker = null;
			dispatchEvent(event);
		});
		worker.doWork.add(function(_)
		{
			var event:Event = null;

			try
			{
				event = work();
			}
			catch (e:Dynamic)
			{
				event = __createIoErrorEvent(e);

				if (event == null)
				{
					worker.sendError(e);
					return;
				}
			}

			// don't dispatch events directly from doWork because the listeners
			// will be called in the wrong thread
			worker.sendComplete(event);
		});

		worker.run();
	}

	@:noCompletion private function __setPath(path:String):Void
	{
		path = __joinPath(__splitPath(path));
		__updateFileStats(path);
		__path = path;
	}

	/**
		The root of a path, as "C:\", "\\server\" or "/", and the names after it, without "." and "..". The root of a
		relative path, which Flash refuses, is empty, and what is relative in it stays.
	**/
	@:noCompletion private static function __splitPath(path:String):Array<String>
	{
		var root = "";

		#if windows
		path = path.split("\\").join("/");

		if (path.charAt(1) == ":" && (path.length == 2 || path.charAt(2) == "/"))
		{
			root = path.substr(0, 2) + separator;
			path = path.substr(2);
		}
		else if (StringTools.startsWith(path, "//") && path.length > 2 && path.charAt(2) != "/")
		{
			var end = path.indexOf("/", 2);
			if (end == -1) end = path.length;
			root = "\\\\" + path.substring(2, end) + separator;
			path = path.substr(end);
		}
		else
		#end
		if (path.charAt(0) == "/")
		{
			root = separator;
		}

		var parts = [root];

		for (part in path.split("/"))
		{
			if (part == "" || (root != "" && part == ".")) continue;

			if (root != "" && part == "..")
			{
				if (parts.length > 1) parts.pop();
			}
			else
			{
				parts.push(part);
			}
		}

		return parts;
	}

	// Runs a program of the system, and gives what it writes, or null when it could not do it
	@:noCompletion private static function __runTool(command:String, arguments:Array<String>):String
	{
		try
		{
			var process = new Process(command, arguments);
			var output = process.stdout.readAll().toString();
			var exitCode = process.exitCode();
			process.close();
			return exitCode == 0 ? output : null;
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}

	@:noCompletion private static function get_applicationDirectory():File
	{
		return new File(Path.removeTrailingSlashes(System.applicationDirectory));
	}

	@:noCompletion private static function get_applicationStorageDirectory():File
	{
		return new File(Path.removeTrailingSlashes(System.applicationStorageDirectory));
	}

	@:noCompletion private static function get_cacheDirectory():File
	{
		#if (lime >= "8.4.0")
		var path = System.cacheDirectory;
		#else
		var path:String = null;
		#end
		if (path == null) path = Path.directory(__getTempPath(false));
		return new File(Path.removeTrailingSlashes(path));
	}

	@:noCompletion private static function get_documentsDirectory():File
	{
		return new File(Path.removeTrailingSlashes(System.documentsDirectory));
	}

	@:noCompletion private static function get_desktopDirectory():File
	{
		return new File(Path.removeTrailingSlashes(System.desktopDirectory));
	}

	@:noCompletion private static function get_userDirectory():File
	{
		return new File(Path.removeTrailingSlashes(System.userDirectory));
	}

	@:noCompletion private static function get_workingDirectory():File
	{
		return new File(Path.removeTrailingSlashes(Sys.getCwd()));
	}

	@:noCompletion override private function get_creationDate():Date
	{
		__updateFileStats();
		return creationDate;
	}

	@:noCompletion private static inline function get_lineEnding():String
	{
		#if windows
		return "\r\n";
		#else
		return "\n";
		#end
	}

	@:noCompletion override private function get_modificationDate():Date
	{
		__updateFileStats();
		return modificationDate;
	}

	@:noCompletion private static function get_permissionStatus():PermissionStatus
	{
		return GRANTED;
	}

	@:noCompletion private static function get_systemCharset():String
	{
		return CharacterSet.getSystemName();
	}

	@:noCompletion private inline static function get_separator():String
	{
		#if windows
		return "\\";
		#else
		return "/";
		#end
	}

	@:noCompletion override private function get_size():Float
	{
		__updateFileStats();
		return size;
	}

	@:noCompletion private function get_nativePath():String
	{
		return __path;
	}

	@:noCompletion private function set_nativePath(path:String):String
	{
		if (path == null) return __path = null;

		if (StringTools.startsWith(path, "app:"))
		{
			// TODO: Prevent writing
			path = File.applicationDirectory.nativePath + separator + path.substr(4);
		}
		else if (StringTools.startsWith(path, "app-storage:"))
		{
			path = File.applicationStorageDirectory.nativePath + separator + path.substr(12);
		}

		#if windows
		if (path.indexOf("%") > -1)
		{
			path = __replaceWindowsEnvVars(path);
		}
		#else
		path = path.split("\\").join("/");
		#end

		// AIR refuses every relative path
		if (__splitPath(path)[0] == "" && Path.directory(path).length == 0)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		__setPath(path);
		return __path;
	}

	@:noCompletion private function get_url():String
	{
		__checkPath();

		// TODO: use app: and app-storage: protocols instead of file:, when path is relative to those directories
		var path = __path;

		#if windows
		// convert to forward slashes for URLs
		path = path.split("\\").join("/");
		if (!StringTools.startsWith(path, "/"))
		{
			path = "/" + path;
		}
		#end

		// StringTools.urlEncode() doesn't leave the same characters alone on every target
		var bytes = Bytes.ofString(path);
		var encoded = new StringBuf();
		encoded.add("file://");

		for (i in 0...bytes.length)
		{
			var code = bytes.get(i);

			if ((code >= "a".code && code <= "z".code) || (code >= "A".code && code <= "Z".code) || (code >= "0".code && code <= "9".code)
				|| "/:!'()*-._~".indexOf(String.fromCharCode(code)) != -1)
			{
				encoded.addChar(code);
			}
			else
			{
				encoded.add("%" + StringTools.hex(code, 2).toLowerCase());
			}
		}

		return encoded.toString();
	}

	@:noCompletion private function set_url(value:String):String
	{
		var scheme = value == null ? -1 : value.indexOf(":");
		var directory:File = null;

		switch (scheme == -1 ? "" : value.substr(0, scheme).toLowerCase())
		{
			case "app":
				directory = File.applicationDirectory;
			case "app-storage":
				directory = File.applicationStorageDirectory;
			case "file":
			default:
				throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		value = value.substr(scheme + 1);

		var slashes = 0;
		while (value.charAt(slashes) == "/") slashes++;
		value = value.substr(slashes);

		if (directory == null && slashes == 0 && value == "")
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		// a query and a fragment are no part of the path, and an escape that is none ends it
		var end = ~/[?#]|%00|%(?![0-9A-Fa-f][0-9A-Fa-f])/;
		if (end.match(value)) value = end.matchedLeft();
		value = StringTools.urlDecode(StringTools.replace(value, "+", "%2B"));

		if (directory != null)
		{
			// ".." doesn't lead out of the directory
			var parts = __splitPath(separator + value);
			parts[0] = directory.nativePath;
			__setPath(__joinPath(parts));
			return url;
		}

		#if windows
		if (~/^[A-Za-z][:|]([\\\/]|$)/.match(value))
		{
			// the slash in file:///C:/ is not a part of the path
			value = value.charAt(0) + ":" + value.substr(2);
		}
		else if (slashes > 3)
		{
			value = "\\\\" + value;
		}
		else
		#end
		value = separator + value;

		__setPath(value);
		return url;
	}

	@:noCompletion private function get_downloaded():Bool
	{
		__checkPath();
		if (!exists || isDirectory) return false;

		switch (Sys.systemName())
		{
			case "Windows":
				var zone = try sys.io.File.getContent(__path + ":Zone.Identifier") catch (e:Dynamic) "";
				// 3 is the internet and 4 a site that is not trusted
				return ~/^\[ZoneTransfer\][\s\S]*^ZoneId=[34]\s*$/m.match(zone);

			case "Mac":
				return __runTool("xattr", ["-p", "com.apple.quarantine", __path]) != null;

			default:
				return false;
		}
	}

	@:noCompletion private function set_downloaded(value:Bool):Bool
	{
		__checkPath();
		if (!exists || isDirectory) return value;

		switch (Sys.systemName())
		{
			case "Windows":
				try
				{
					if (value) sys.io.File.saveContent(__path + ":Zone.Identifier", "[ZoneTransfer]\r\nZoneId=3\r\n");
					else FileSystem.deleteFile(__path + ":Zone.Identifier");
				}
				catch (e:Dynamic)
				{
					// There was no mark to take off, or the drive has none
				}

			case "Mac":
				// The flags of a file that a program downloaded and the user has not opened yet, the time, and the program
				if (value) __runTool("xattr", ["-w", "com.apple.quarantine", "0081;" + StringTools.hex(Std.int(Date.now().getTime() / 1000), 8).toLowerCase() + ";OpenFL;", __path]);
				else __runTool("xattr", ["-d", "com.apple.quarantine", __path]);

			default:
		}

		return value;
	}

	@:noCompletion private function get_isPackage():Bool
	{
		__checkPath();
		if (Sys.systemName() != "Mac" || !isDirectory) return false;

		var types = __runTool("mdls", ["-name", "kMDItemContentTypeTree", __path]);
		return types != null && types.indexOf("com.apple.package") != -1;
	}

	@:noCompletion private function get_isSymbolicLink():Bool
	{
		__checkPath();
		#if (lime >= "8.4.0")
		return System.isSymbolicLink(__path);
		#else
		return false;
		#end
	}

	@:noCompletion private function get_preventBackup():Bool
	{
		return false;
	}

	@:noCompletion private function set_preventBackup(value:Bool):Bool
	{
		return value;
	}

	@:noCompletion private function get_spaceAvailable():Float
	{
		__checkPath();
		#if (lime >= "8.4.0")
		return exists ? Math.max(0, System.getFreeSpace(__path)) : 0;
		#else
		return 0;
		#end
	}

	@:noCompletion private function get_exists():Bool
	{
		// Flash throws an error for a file without a path
		if (__path == null) return false;
		// for Flash a link is there also where it leads nowhere, which Haxe doesn't say on every target
		return FileSystem.exists(__path) #if windows || __isLink(__path) #end;
	}

	@:noCompletion private function get_isHidden():Bool
	{
		// Flash throws an error for a file without a path
		if (__path == null) return false;

		#if (lime >= "8.4.0")
		return System.isHidden(__path);
		#elseif windows
		return __winGetHiddenAttr();
		#else
		return name.charAt(0) == ".";
		#end
	}

	@:noCompletion private function get_isDirectory():Bool
	{
		// isDirectory throws an exception if the file doesn't exist
		return exists && __isDirectory(__path);
	}

	@:noCompletion private function get_parent():File
	{
		__checkPath();

		var parts = __splitPath(__path);
		// a root, or a relative path, which Flash refuses
		if (parts.length == 1 || (parts[0] == "" && parts.length == 2)) return null;

		parts.pop();
		return __fromPath(__joinPath(parts));
	}
}
#else
#if air
typedef File = flash.filesystem.File;
#end
#end
