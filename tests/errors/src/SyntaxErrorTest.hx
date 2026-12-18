package;

import openfl.errors.Error;
import openfl.errors.SyntaxError;
import utest.Assert;
import utest.Test;

class SyntaxErrorTest extends Test
{
	public function test_new_()
	{
		var syntaxError = new SyntaxError();
		Assert.notNull(syntaxError);
		Assert.isOfType(syntaxError, Error);
	}

	public function test_name()
	{
		Assert.equals("SyntaxError", new SyntaxError().name);
	}

	public function test_message()
	{
		Assert.equals("", new SyntaxError().message);
		Assert.equals("boom", new SyntaxError("boom").message);
	}

	// Flash's top-level error classes keep the id: DefinitionError, EvalError, URIError and VerifyError do in Flash Player's output (Ruffle's error_tostring_more test)
	public function test_errorID()
	{
		Assert.equals(0, new SyntaxError().errorID);
		Assert.equals(1090, new SyntaxError("boom", 1090).errorID);
	}

	public function test_toString()
	{
		// as in Flash: the name, then the message if there is one
		Assert.equals("SyntaxError", Std.string(new SyntaxError()));
		Assert.equals("SyntaxError: boom", Std.string(new SyntaxError("boom")));
	}

	public function test_catchAsError()
	{
		var caught:Error = null;

		try
		{
			throw new SyntaxError("boom");
		}
		catch (e:Error)
		{
			caught = e;
		}

		Assert.isOfType(caught, SyntaxError);
		Assert.equals("boom", caught.message);
	}
}
