# SQLiteIO

SQLiteIO is an optional ChucK chugin for local SQLite databases. The multimedia CMake build includes it when `pkg-config` finds `sqlite3`. Set `MULTIMEDIA_SQLITE=OFF` to omit it.

```chuck
@import "SQLiteIO";

SQLiteIO db;
if(!db.open("notes.db", 0)) me.exit();
if(!db.prepare("CREATE TABLE IF NOT EXISTS notes (label TEXT)") || db.step() != 0)
    me.exit();
if(!db.prepare("INSERT INTO notes VALUES (?1)") ||
   !db.bindText(1, "first note") || db.step() != 0)
    me.exit();
if(!db.prepare("SELECT label FROM notes")) me.exit();
while(db.step() == 1) <<< db.columnText(0) >>>;
db.close();
```

`open(path, readOnly)` accepts `0` for read/write with file creation and `1` for read-only access. Use `:memory:` for an in-memory database. Each object owns one connection and one active statement. A successful `prepare` replaces that statement. `finalize()` releases it while keeping the connection open. `reset()` rewinds it and retains its parameter bindings.

Parameters use one-based indices with `bindInt`, `bindFloat`, `bindText` and `bindNull`. `step()` returns `1` for a row, `0` for completion and `-1` for an error. Read columns on the current row using zero-based indices. `columnType()` returns SQLite's type code (integer 1, real 2, text 3, blob 4, NULL 5), or 0 for an invalid column. The typed getters use SQLite's coercion rules. Text uses ChucK strings and the API exposes integer, real, text and NULL bindings.

Transactions use SQL statements such as `BEGIN`, `COMMIT` and `ROLLBACK`, each prepared and stepped individually. `code()` and `error()` expose the latest SQLite status code and its standard description. Calls are synchronous. Run database operations outside timing-sensitive audio shreds.

The Windows multimedia build stages the SQLite DLL alongside the other chugin dependencies. The smoke fixture `sqlite_io_test.ck` accepts a fresh database filename as its first ChucK argument and prints `SQLITE_SMOKE_PASS` on success.
