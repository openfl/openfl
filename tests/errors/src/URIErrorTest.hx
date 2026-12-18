package;

import openfl.errors.Error;
import openfl.errors.URIError;
import utest.Assert;
import utest.Test;

class URIErrorTest extends Test
{
	public function test_new_()
	{
		var uriError = new URIError();
		Assert.notNull(uriError);
		Assert.isOfType(uriError, Error);
	}

	public function test_name()
	{
		Assert.equals("URIError", new URIError().name);
	}

	public function test_message()
	{
		Assert.equals("", new URIError().message);
		Assert.equals("boom", new URIError("boom").message);
	}

	#if !flash
	// Flash's own URIError takes only a message
	public function test_errorID()
	{
		Assert.equals(0, new URIError().errorID);
		Assert.equals(1052, new URIError("boom", 1052).errorID);
	}
	#end

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one
		Assert.equals("URIError", Std.string(new URIError()));
		Assert.equals("URIError: boom", Std.string(new URIError("boom")));
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new URIError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, URIError);
		Assert.equals("boom", caught.message);
	}
}
