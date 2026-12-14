using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudyFlow.Api.Data;

namespace StudyFlow.Api.Controllers;

[ApiController]
[Authorize(Roles = "Student")]
[Route("api/statistics")]
public class StatisticsController : ControllerBase
{
    private readonly StudyFlowDbContext _db;
    public StatisticsController(StudyFlowDbContext db) => _db = db;
    private int UserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    [HttpGet("summary")]
    public async Task<IActionResult> Summary()
    {
        var sessions = await _db.StudySessions.AsNoTracking()
            .Where(s => s.UserId == UserId)
            .Select(s => new { s.StartedAt, s.EndedAt })
            .ToListAsync();

        var allTasks = await _db.Tasks.AsNoTracking()
            .Where(t => t.UserId == UserId)
            .CountAsync();
        var completedTasks = await _db.Tasks.AsNoTracking()
            .Where(t => t.UserId == UserId && t.IsCompleted)
            .CountAsync();

        var last7Start = DateTime.UtcNow.Date.AddDays(-6);
        var totalMinutes = sessions.Sum(s =>
            Math.Max(0, (s.EndedAt - s.StartedAt).TotalMinutes));
        var last7Minutes = sessions.Where(s => s.StartedAt >= last7Start)
            .Sum(s => Math.Max(0, (s.EndedAt - s.StartedAt).TotalMinutes));

        var daily = Enumerable.Range(0, 7)
            .Select(index =>
            {
                var date = last7Start.AddDays(index);
                var minutes = sessions.Where(s => s.StartedAt.Date == date)
                    .Sum(s => Math.Max(0, (s.EndedAt - s.StartedAt).TotalMinutes));
                return new { Date = date.ToString("yyyy-MM-dd"), Minutes = Math.Round(minutes, 1) };
            }).ToList();

        return Ok(new
        {
            SessionCount = sessions.Count,
            TotalMinutes = Math.Round(totalMinutes, 1),
            Last7DaysMinutes = Math.Round(last7Minutes, 1),
            TaskCount = allTasks,
            CompletedTasks = completedTasks,
            DailyMinutes = daily
        });
    }
}
