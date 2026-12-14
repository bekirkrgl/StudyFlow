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
[Route("api/study-plans")]
public class StudyPlansController : ControllerBase
{
    private readonly StudyFlowDbContext _db;
    public StudyPlansController(StudyFlowDbContext db) => _db = db;
    private int UserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
    private async Task<bool> CourseValid(int? courseId) =>
        !courseId.HasValue || await _db.Courses.AnyAsync(c =>
            c.Id == courseId.Value && c.UserId == UserId);

    [HttpGet]
    public async Task<IActionResult> List()
    {
        var items = await _db.StudyPlans.AsNoTracking()
            .Where(p => p.UserId == UserId)
            .OrderBy(p => p.PlannedDate).ThenBy(p => p.StartTime)
            .Select(p => new
            {
                p.Id, p.Title, p.Description, p.CourseId,
                p.PlannedDate, p.StartTime, p.EndTime
            }).ToListAsync();
        return Ok(items);
    }

    private IActionResult? ValidateInput(StudyPlanInput input)
    {
        if (string.IsNullOrWhiteSpace(input.Title)) return BadRequest("Plan başlığı gerekli.");
        if (input.PlannedDate == default) return BadRequest("Geçerli tarih gerekli.");
        if (input.EndTime <= input.StartTime) return BadRequest("Bitiş saati başlangıçtan sonra olmalı.");
        return null;
    }

    [HttpPost]
    public async Task<IActionResult> Create(StudyPlanInput input)
    {
        var invalid = ValidateInput(input);
        if (invalid != null) return invalid;
        if (!await CourseValid(input.CourseId)) return BadRequest("Ders size ait değil.");
        var plan = new StudyPlan
        {
            UserId = UserId, Title = input.Title.Trim(),
            Description = input.Description?.Trim(), CourseId = input.CourseId,
            PlannedDate = input.PlannedDate,
            StartTime = input.StartTime, EndTime = input.EndTime
        };
        _db.StudyPlans.Add(plan);
        await _db.SaveChangesAsync();
        return Ok(new { plan.Id, plan.Title });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, StudyPlanInput input)
    {
        var plan = await _db.StudyPlans.FirstOrDefaultAsync(p =>
            p.Id == id && p.UserId == UserId);
        if (plan == null) return NotFound();
        var invalid = ValidateInput(input);
        if (invalid != null) return invalid;
        if (!await CourseValid(input.CourseId)) return BadRequest("Ders size ait değil.");
        plan.Title = input.Title.Trim();
        plan.Description = input.Description?.Trim();
        plan.CourseId = input.CourseId;
        plan.PlannedDate = input.PlannedDate;
        plan.StartTime = input.StartTime;
        plan.EndTime = input.EndTime;
        await _db.SaveChangesAsync();
        return Ok(new { plan.Id, plan.Title });
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        var plan = await _db.StudyPlans.FirstOrDefaultAsync(p =>
            p.Id == id && p.UserId == UserId);
        if (plan == null) return NotFound();
        _db.StudyPlans.Remove(plan);
        await _db.SaveChangesAsync();
        return NoContent();
    }
}

public class StudyPlanInput
{
    [Required, MaxLength(150)]
    public string Title { get; set; } = string.Empty;
    [MaxLength(500)]
    public string? Description { get; set; }
    public int? CourseId { get; set; }
    public DateOnly PlannedDate { get; set; }
    public TimeOnly StartTime { get; set; }
    public TimeOnly EndTime { get; set; }
}
