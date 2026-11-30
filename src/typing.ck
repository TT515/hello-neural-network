// --------------------------------
// Typing (ask the player for a line of text)
// --------------------------------

// The game asks here; main.ck answers, from an HTML text box on the web (phone keyboards
// only open for real text boxes) or from the terminal when run natively
public class Typing {
    string prompt;
    string answer;
    Event request;
    Event done;
    int busy;

    // Ask and wait for the answer ("" if the player cancels); call from its own shred
    fun string ask(string text) {
        if (busy) return "";
        true => busy;
        text => prompt;
        request.broadcast();
        done => now;
        false => busy;
        return answer;
    }

    // Trim spaces from both ends
    fun static string trim(string text) {
        0 => int start;
        text.length() => int end;
        while (start < end && text.charAt(start) == ' ') start++;
        while (end > start && text.charAt(end - 1) == ' ') end--;
        return text.substring(start, end - start);
    }
}
