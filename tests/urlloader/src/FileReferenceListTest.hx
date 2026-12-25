package;

#if (js && html5)
import js.html.File;
import openfl.net.FileFilter;
import openfl.net.FileReference;
import openfl.net.FileReferenceList;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.events.Event;
import openfl.utils.ByteArray;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

class FileReferenceListTest extends Test
{
	#if (!js || !html5)
	@Ignored
	#end
	public function test_accept()
	{
		#if (js && html5)
		// browsers know extensions only without the asterisk, separated by commas
		var filters = [new FileFilter("Images", "*.jpg;*.png"), new FileFilter("Text", "*.txt")];
		Assert.equals(".jpg,.png,.txt", @:privateAccess FileReference.__getAcceptFilter(filters));
		Assert.isNull(@:privateAccess FileReference.__getAcceptFilter(null));
		#end
	}

	#if (!js || !html5)
	@Ignored
	#end
	@:timeout(5000)
	public function test_select(async:Async)
	{
		#if (js && html5)
		var list = new FileReferenceList();
		var selections = 0;
		list.addEventListener(Event.SELECT, function(_)
		{
			selections++;
			if (selections == 1)
			{
				Assert.equals(2, list.fileList.length);
				Assert.equals("first.txt", list.fileList[0].name);
				Assert.equals("second.PNG", list.fileList[1].name);
				Assert.equals(".txt", list.fileList[0].type);
				Assert.equals(5, list.fileList[0].size);
				Assert.equals("first", list.fileList[0].data.toString());

				// a second choice takes the place of the first
				select(list, [new File(["third"], "third.txt")]);
				return;
			}

			Assert.equals(1, list.fileList.length);
			var file = list.fileList[0];
			Assert.equals("third.txt", file.name);
			file.addEventListener(Event.COMPLETE, function(_)
			{
				Assert.equals("third", file.data.toString());
				async.done();
			});
			file.load();
		});
		select(list, [new File(["first"], "first.txt"), new File(["2"], "second.PNG")]);
		#else
		async.done();
		#end
	}

	#if (!js || !html5)
	@Ignored
	#end
	@:timeout(5000)
	public function test_upload(async:Async)
	{
		#if (js && html5)
		var file = new UploadedFile(function(data)
		{
			Assert.equals("content", data);
			async.done();
		});
		@:privateAccess file.__setFile(new File(["content"], "file.txt"));
		file.upload(new URLRequest("http://localhost/"));
		#else
		async.done();
		#end
	}

	#if (js && html5)
	private static function select(list:FileReferenceList, files:Array<File>):Void
	{
		@:privateAccess list.fileInput_onChange({target: {files: files}});
	}
	#end
}

#if (js && html5)
private class UploadedFile extends FileReference
{
	private var callback:String->Void;

	public function new(callback:String->Void)
	{
		super();
		this.callback = callback;
	}

	private override function __uploadFileBytes(urlLoader:URLLoader, request:URLRequest, uploadDataFieldName:String, fileBytes:ByteArray):Void
	{
		callback(fileBytes.toString());
	}
}
#end
