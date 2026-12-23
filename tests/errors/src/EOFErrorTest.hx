package;

import openfl.errors.EOFError;
import openfl.errors.IOError;
import utest.Assert;
import utest.Test;

class EOFErrorTest extends Test
{
	public function test_new_()
	{
		var eofError = new EOFError();
		Assert.isOfType(eofError, IOError);
		Assert.equals("", eofError.message);
		Assert.equals(0, eofError.errorID);

		eofError = new EOFError("m", 5);
		Assert.equals("m", eofError.message);
		Assert.equals(5, eofError.errorID);

		// the number is no more than the program gives
		eofError = new EOFError("End of file");
		Assert.equals("End of file", eofError.message);
		Assert.equals(0, eofError.errorID);
	}
}
