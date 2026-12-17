// Database access. The website never builds SQL from user input: every value is sent as a
// typed parameter, and every action calls a Milestone 2 procedure, function or view.
const sql = require('mssql/msnodesqlv8');
const config = require('./config');

let poolPromise = null;

function connectionString(driver) {
  const c = config.db;
  const auth = c.user ? `Uid=${c.user};Pwd=${c.password};` : 'Trusted_Connection=yes;';
  return `Driver={${driver}};Server=${c.server};Database=${c.database};${auth}TrustServerCertificate=yes;`;
}

async function connect() {
  let lastError;
  for (const driver of config.db.drivers) {
    const cs = connectionString(driver);
    const pool = new sql.ConnectionPool({
      connectionString: cs,
      // mssql re-parses connection strings and drops the backslash of "(localdb)\Instance",
      // so the exact string is handed to the ODBC driver here.
      beforeConnect: cfg => { cfg.conn_str = cs; },
      options: { useUTC: true }
    });
    try {
      await pool.connect();
      console.log(`Connected to ${config.db.database} on ${config.db.server} using "${driver}".`);
      return pool;
    } catch (err) {
      lastError = err;
    }
  }
  throw lastError;
}

function getPool() {
  if (!poolPromise) poolPromise = connect().catch(err => { poolPromise = null; throw err; });
  return poolPromise;
}

// ---- turning form values into typed parameters -------------------------------------
const blank = v => v === undefined || v === null || (typeof v === 'string' && v.trim() === '');
const toStr = v => (blank(v) ? null : String(v).trim());
const toInt = v => (blank(v) || !Number.isFinite(Number(v)) ? null : Math.trunc(Number(v)));
const toNum = v => (blank(v) || !Number.isFinite(Number(v)) ? null : Number(v));
const toBit = v => (blank(v) ? null : v === true || v === 1 || v === '1' || v === 'true' || v === 'on');

// Each helper returns [type, value]. Dates and times are sent as text in ISO form
// (2026-12-03, 09:30); SQL Server converts them to DATE / TIME exactly.
const T = {
  int: v => [sql.Int, toInt(v)],
  str: (v, n) => [sql.VarChar(n), toStr(v)],
  char: (v, n) => [sql.Char(n), toStr(v)],
  dec: v => [sql.Decimal(10, 2), toNum(v)],
  date: v => [sql.VarChar(10), toStr(v)],
  time: v => [sql.VarChar(8), toStr(v)],
  bit: v => [sql.Bit, toBit(v)]
};

function bind(request, params = {}) {
  for (const [name, [type, value]] of Object.entries(params)) request.input(name, type, value);
  return request;
}

// Runs a stored procedure. Returns its return code (0 = success) and any OUTPUT values.
async function proc(name, params = {}, outputs = {}) {
  const pool = await getPool();
  const request = bind(pool.request(), params);
  for (const [k, type] of Object.entries(outputs)) request.output(k, type);
  const result = await request.execute(name);
  return { code: result.returnValue, output: result.output || {}, rows: result.recordset || [] };
}

// Reads rows from a view or a table-valued function.
async function rows(text, params = {}) {
  const pool = await getPool();
  const result = await bind(pool.request(), params).query(text);
  return result.recordset || [];
}

async function one(text, params = {}) {
  return (await rows(text, params))[0] || null;
}

// The database clock (GETDATE()), read with the same convention as every other datetime.
async function now() {
  const r = await one('SELECT GETDATE() AS now');
  return r.now;
}

module.exports = { sql, T, proc, rows, one, now, getPool, toInt, toNum, toStr };
