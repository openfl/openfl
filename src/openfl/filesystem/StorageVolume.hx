package openfl.filesystem;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
/**
	A StorageVolume object holds what is known of a mass storage volume, such as a
	hard disk or a USB drive.

	Get the volumes with the `getStorageVolumes()` method of the StorageVolumeInfo
	object. The StorageVolumeInfo object also dispatches an event, with a
	StorageVolume object, as a volume is mounted.

	@see `openfl.filesystem.StorageVolumeInfo`
	@see `openfl.events.StorageVolumeChangeEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StorageVolume
{
	/**
		The letter of the drive on Windows, such as `"C"`, and `null` on other
		systems.
	**/
	public var drive(default, null):String;

	/**
		The type of the file system on the volume, such as `"NTFS"`, `"FAT32"` or
		`"apfs"`.
	**/
	public var fileSystemType(default, null):String;

	/**
		Whether the operating system treats the volume as one that can be removed,
		such as a USB drive.
	**/
	public var isRemovable(default, null):Bool;

	/**
		Whether files can be written to the volume.
	**/
	public var isWritable(default, null):Bool;

	/**
		The name of the volume, or `null` when it has none.
	**/
	public var name(default, null):String;

	/**
		The root directory of the volume.
	**/
	public var rootDirectory(default, null):File;

	/**
		Creates a StorageVolume object. Applications do not call this constructor.

		@param rootDirPath The root directory of the volume.
		@param name        The name of the volume, or `null`.
		@param writable    Whether files can be written to the volume.
		@param removable   Whether the volume can be removed.
		@param fileSysType The type of the file system.
		@param drive       The letter of the drive, or `null`.
	**/
	public function new(rootDirPath:File, name:String, writable:Bool, removable:Bool, fileSysType:String, drive:String)
	{
		rootDirectory = rootDirPath;
		this.name = name;
		isWritable = writable;
		isRemovable = removable;
		fileSystemType = fileSysType;
		this.drive = drive;
	}

	@:noCompletion private function toString():String
	{
		return "[object StorageVolume]";
	}
}
#else
#if air
typedef StorageVolume = flash.filesystem.StorageVolume;
#end
#end
