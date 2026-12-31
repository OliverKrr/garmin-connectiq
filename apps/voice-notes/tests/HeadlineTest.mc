import Toybox.Lang;
import Toybox.Test;

(:test)
function headline_saysUploadedOnlyWhenThereAreNotes(logger as Test.Logger) as Boolean {
    Test.assertEqual(NotesView.headline(0, 0), "no notes yet");
    Test.assertEqual(NotesView.headline(0, 3), "all uploaded");
    Test.assertEqual(NotesView.headline(2, 3), "2 waiting");
    return true;
}
