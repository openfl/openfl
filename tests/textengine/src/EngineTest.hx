package;

import haxe.PosInfos;
import openfl.Vector;
import openfl.errors.Error;
import openfl.text.engine.ContentElement;
import utest.Assert;
import utest.Test;

/**
	What the tests of this group share. The expected values in all of them are what AIR 32
	on Windows gives.
**/
class EngineTest extends Test
{
	private function assertError(type:Class<Dynamic>, id:Int, call:Void->Void, ?parameter:String, ?pos:PosInfos):Void
	{
		try
		{
			call();
		}
		catch (e:Dynamic)
		{
			Assert.isOfType(e, type, pos);
			var error:Error = cast e;
			Assert.equals(id, error.errorID, pos);
			Assert.equals("Error #" + id + ": ", error.message.substr(0, 13), pos);
			if (parameter != null) Assert.isTrue(error.message.indexOf("Parameter " + parameter + " must be ") > -1, error.message, pos);
			return;
		}
		Assert.fail("no error", pos);
	}

	private function list(elements:Array<ContentElement>):Vector<ContentElement>
	{
		var result = new Vector<ContentElement>();
		for (element in elements) result.push(element);
		return result;
	}
}
