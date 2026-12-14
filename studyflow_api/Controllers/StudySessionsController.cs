using System.ComponentModel.DataAnnotations;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudyFlow.Api.Data;
using StudyFlow.Api.Models;

namespace StudyFlow.Api.Controllers;

[ApiController]
[Authorize(Roles = "Student")]
[Route("api/study-sessions")]
public class StudySessionsController : ControllerBase
{
    private readonly StudyFlowDbContext _db;
    public StudySessionsController(StudyFlowDbContext db) => _db = db;
    private int UserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    [HttpGet]
    public async Task<IActionResult> List()
    {
        var sessions = await _db.StudySessions.AsNoTracking()
            .Where(s => s.UserId == UserId)
            .OrderByDescending(s => s.StartedAt)
            .Select(s => new
            {
                s.Id, s.CourseId, s.StartedAt, s.EndedAt, s.Notes
            }).ToListAsync();
        return Ok(sessions);
    }

    [HttpPost]
    public async Task<IActionResult> Create(StudySessionInput input)
    {
        var start = input.StartedAt.ToUniversalTime();
        var end = input.EndedAt.ToUniversalTime();
        if (start == default || end <= start || end - start > TimeSpan.FromHours(24))
            return BadRequest("Oturum süresi 0 ile 24 saat arasında olmalı.");
        if (end > DateTime.UtcNow.AddMinutes(2))
            return BadRequest("Gelecekte biten çalışma kaydı oluşturulamaz.");
        if (input.CourseId.HasValue && !await _db.Courses.AnyAsync(c =>
            c.Id == input.CourseId.Value && c.UserId == UserId))
            return BadRequest("Ders size ait değil.");

        var session = new StudySession
        {
            UserId = UserId, CourseId = input.CourseId,
            StartedAt = start, EndedAt = end, Notes = input.Notes?.Trim()
        };
        _db.StudySessions.Add(session);
        await _db.SaveChangesAsync();
        return Ok(new { session.Id, session.StartedAt, session.EndedAt });
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        var session = await _db.StudySessions.FirstOrDefaultAsync(s =>
            s.Id == id && s.UserId == UserId);
        if (session == null) return NotFound();
        _db.StudySessions.Remove(session);
        await _db.SaveChangesAsync();
        return NoContent();
    }
}

public class StudySessionInput
{
    public int? CourseId { get; set; }
    public DateTime StartedAt { get; set; }
    public DateTime EndedAt { get; set; }
    [MaxLength(500)]
    public string? Notes { get; set; }
}
