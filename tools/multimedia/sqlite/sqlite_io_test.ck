@import "SQLiteIO";

fun int check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    return ok;
}

fun int execute(SQLiteIO db, string sql) {
    return db.prepare(sql) && db.step()==0;
}

SQLiteIO db, reader;
me.arg(0)=>string path;
check(db.open(path,0) && execute(db,"CREATE TABLE notes(id INTEGER, label TEXT, gain REAL, optional TEXT)"),
      "create database");
check(execute(db,"BEGIN") && db.prepare("INSERT INTO notes VALUES(?1,?2,?3,?4)") &&
      db.bindInt(1,4294967297) && db.bindText(2,"it's a note") && db.bindFloat(3,0.5) &&
      db.bindNull(4) && db.step()==0 && db.step()==0 && execute(db,"COMMIT"),"bound transaction");
check(execute(db,"BEGIN") && execute(db,"DELETE FROM notes") && execute(db,"ROLLBACK"),
      "rollback");
check(db.prepare("SELECT id,label,gain,optional FROM notes; -- retained statement") &&
      !db.prepare("SELECT 1; SELECT 2") && db.columnCount()==4 && db.step()==1 &&
      db.columnInt(0)==4294967297 && db.columnText(1)=="it's a note" &&
      db.columnFloat(2)==0.5 && db.columnType(3)==5 && db.step()==0,
      "read a row and reject multiple statements");
check(db.reset() && db.step()==1, "reset query");
db.close();
check(reader.open(path,1) && reader.prepare("DELETE FROM notes") && reader.step()==-1 &&
      reader.code()==8 && execute(reader,"BEGIN") && reader.prepare("SELECT count(*) FROM notes") &&
      reader.step()==1 && reader.columnInt(0)==1,"read-only persistence");
reader.close();
check(db.open(":memory:",0) && db.prepare("SELECT ?1") && !db.bindInt(0,1) &&
      db.bindInt(1,5) && db.step()==1 && db.columnInt(0)==5 && db.reset() &&
      db.bindInt(1,7) && db.step()==1 && db.columnInt(0)==7,"in-memory reset and rebind");
<<< "SQLITE_SMOKE_PASS" >>>;
